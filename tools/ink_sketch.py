"""Turns a frame of the game into a pen drawing that can be drawn again, stroke by stroke.

    python tools/ink_sketch.py <source image> <out.png> [left top right bottom]   (crop, 0..1)

Contours are found, thinned to a line and walked with a nib; shadow is hatched in up to three
directions. Red holds the ink, green holds the moment (0..1) at which the pen passes that point,
so shaders/ink_drawing.gdshader only has to compare it with a clock.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from skimage import exposure, morphology

W, H = 1280, 800
SS = 2


def load(path, crop):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    im = im.crop((int(crop[0] * w), int(crop[1] * h), int(crop[2] * w), int(crop[3] * h)))
    k = max(W / im.width, H / im.height)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    x, y = (im.width - W) // 2, (im.height - H) // 2
    a = np.asarray(im.crop((x, y, x + W, y + H)), float) / 255
    g = a @ (.30, .56, .14)
    g = g / max(np.percentile(g, 99.5), 1e-3)
    return exposure.equalize_adapthist(np.clip(g, 0, 1), kernel_size=(H // 3, W // 3), clip_limit=.012)


def walk(mask):
    """Skeleton pixels to polylines."""
    left = {(y, x) for y, x in zip(*np.nonzero(mask))}
    near = [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)]
    ends = [p for p in left if sum((p[0] + a, p[1] + b) in left for a, b in near) == 1]
    out = []
    for start in ends + sorted(left):
        if start not in left:
            continue
        line, p, way = [start], start, (0, 0)
        left.discard(start)
        while True:
            opts = [(p[0] + a, p[1] + b) for a, b in near if (p[0] + a, p[1] + b) in left]
            if not opts:
                break
            q = max(opts, key=lambda o: (o[0] - p[0]) * way[0] + (o[1] - p[1]) * way[1])
            way = (way[0] * .7 + q[0] - p[0], way[1] * .7 + q[1] - p[1])
            left.discard(q)
            line.append(q)
            p = q
        out.append(line)
    return out


def main(src, dst, crop):
    rng = np.random.default_rng(len(src))
    g = load(src, crop)
    strokes = []                       # (order key, points [(x, y)], width)
    a, b = nd.gaussian_filter(g, 1.3), nd.gaussian_filter(g, 2.4)
    dog = a - .985 * b
    mag = nd.gaussian_gradient_magnitude(g, 1.6)
    edge = (dog < -.004 + .010 * a) & (mag > np.percentile(mag, 72))
    edge = morphology.remove_small_objects(edge, 60)
    for line in walk(morphology.skeletonize(edge)):
        if len(line) < 14:
            continue
        p = np.array(line, float)[:, ::-1]
        p = np.stack([nd.gaussian_filter1d(p[:, i], 2.2, mode="nearest") for i in (0, 1)], 1)[::3]
        m = float(np.mean([mag[min(H - 1, int(y)), min(W - 1, int(x))] for x, y in p]))
        strokes.append((0, p + rng.normal(0, .25, p.shape), min(2.3, .9 + 9 * m)))
    tone = nd.gaussian_filter(g, 4.5)
    for level, ang, gap in ((.40, 52, 7.5), (.24, 128, 8.0), (.12, 8, 7.0)):
        d = np.array((np.cos(np.radians(ang)), np.sin(np.radians(ang))))
        n = np.array((-d[1], d[0]))
        for off in np.arange(-1500, 1500, gap):
            run = []
            ts = np.arange(-1500, 1500, 5.0)
            for t in ts:
                x, y = np.array((W / 2, H / 2)) + n * (off + 1.4 * np.sin(t * .013 + off)) + d * t
                inside = 0 <= x < W - 1 and 0 <= y < H - 1 and tone[int(y), int(x)] < level + .02 * np.sin(off * 7.3 + t * .05)
                if inside:
                    run.append((x, y))
                if run and (not inside or len(run) > 26 + 14 * rng.random()):
                    if len(run) > 3:
                        q = np.array(run) + rng.normal(0, .35, (len(run), 2))
                        strokes.append((1, q, .75 + .35 * rng.random()))
                    run = [] if not inside else []
    # The order a hand would take: the big lines first, near things together, then the shading.
    lines = [s for s in strokes if s[0] == 0]
    hatch = [s for s in strokes if s[0] == 1]
    lines.sort(key=lambda s: (0 if len(s[1]) > 45 else 1, int(s[1][0][0] / 210), s[1][0][1]))
    hatch.sort(key=lambda s: (int((s[1][0][0] + s[1][0][1] * .5) / 120), s[1][0][1]))
    timed = []
    for group, t0, t1 in ((lines, .0, .62), (hatch, .40, 1.0)):
        total = sum(len(s[1]) + 4 for s in group) or 1
        at = 0
        for s in group:
            u0 = t0 + (t1 - t0) * at / total
            at += len(s[1]) + 4
            timed.append((u0, t0 + (t1 - t0) * at / total + .004, s))
    ink = Image.new("L", (W * SS, H * SS), 0)
    when = Image.new("L", (W, H), 255)
    di, dw = ImageDraw.Draw(ink), ImageDraw.Draw(when)
    for u0, u1, (_, p, w) in sorted(timed, key=lambda q: -q[0]):
        k = len(p)
        for i in range(k - 1):
            f = (i + .5) / k
            ww = w * (.45 + .75 * np.sin(np.pi * min(1, f * 1.15 + .06)) ** .6)      # the nib presses, then lifts
            di.line([tuple(p[i] * SS), tuple(p[i + 1] * SS)], fill=int(150 + 95 * min(1, ww)), width=max(1, round(ww * SS)))
            dw.line([tuple(p[i]), tuple(p[i + 1])], fill=int(2 + 250 * (u0 + (u1 - u0) * f)), width=int(ww + 3))
    ink = np.asarray(ink.resize((W, H), Image.LANCZOS), float)
    yy, xx = np.mgrid[0:H, 0:W]
    # An unfinished edge, the way a page of a sketchbook runs out.
    rag = nd.gaussian_filter(rng.standard_normal((H, W)), 26)
    rag /= np.abs(rag).max()
    e = np.minimum(np.minimum(xx, W - xx) / 130, np.minimum(yy, H - yy) / 100) + rag * .55
    ink *= np.clip(e * 1.5 - .15, 0, 1)
    out = np.zeros((H, W, 3), np.uint8)
    out[..., 0] = np.clip(ink, 0, 255)
    out[..., 1] = np.asarray(when)
    Image.fromarray(out).save(dst, optimize=True)
    print(dst, len(lines), "lines", len(hatch), "hatches")


if __name__ == "__main__":
    c = [float(v) for v in sys.argv[3:7]] or [0, 0, 1, 1]
    main(sys.argv[1], sys.argv[2], c)
