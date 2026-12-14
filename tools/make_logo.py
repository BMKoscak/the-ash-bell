"""Builds The Ash Bell logo (transparent PNG) from Cinzel and a drawn bell emblem.

    python -I tools/make_logo.py <out.png> [width]

Layers: a cast-bronze bell silhouette with a crack of ember light, the wordmark in
Cinzel Black with a bone-to-brass gradient, a chiselled bevel, soot shadow and a
thin ember underglow, plus a rule with "OCCULT WESTERN" set in small caps.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

OUT = sys.argv[1]
W = int(sys.argv[2]) if len(sys.argv) > 2 else 2400
S = W / 2400.0
H = int(1000 * S)
FONT = "assets/fonts/Cinzel.ttf"


def font(size, weight=900):
    f = ImageFont.truetype(FONT, int(size * S))
    try:
        f.set_variation_by_axes([weight])
    except Exception:
        pass
    return f


def mask_text(text, f, tracking):
    """Text as an L mask, with manual letter spacing."""
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    widths = [d.textlength(c, font=f) for c in text]
    total = sum(widths) + tracking * S * (len(text) - 1)
    return m, d, widths, total


def place_text(text, f, tracking, cx, top):
    m, d, widths, total = mask_text(text, f, tracking)
    x = cx - total / 2
    for c, w in zip(text, widths):
        d.text((x, top), c, font=f, fill=255)
        x += w + tracking * S
    return m


def gradient(top_col, bot_col, y0, y1):
    g = np.zeros((H, W, 3), np.float32)
    ys = np.clip((np.arange(H) - y0) / max(1, (y1 - y0)), 0, 1)[:, None]
    for i in range(3):
        g[:, :, i] = (top_col[i] * (1 - ys) + bot_col[i] * ys)
    return g


def bell_mask(cx, top, h):
    """A cast bell: crown loop, shoulder, waist and flared lip."""
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    w = h * 0.92
    # Smooth bronze-bell profile: domed shoulder, gently concave waist, flared lip.
    def r_at(t):
        if t < 0.14:
            return 0.07 + 0.17 * np.sin(t / 0.14 * np.pi / 2)
        u = (t - 0.14) / 0.80
        return 0.24 + 0.07 * u + 0.19 * u ** 3.2
    ts = np.linspace(0.02, 0.94, 60)
    right = [(cx + r_at(t) * w, top + t * h) for t in ts]
    left = [(cx - r_at(t) * w, top + t * h) for t in reversed(ts)]
    pts = right + left
    d.polygon(pts, fill=255)
    # Lip bead.
    d.rounded_rectangle((cx - 0.52 * w, top + 0.92 * h, cx + 0.52 * w, top + 0.98 * h), radius=int(0.03 * h), fill=255)
    # Crown loop.
    lw = max(2, int(0.045 * h))
    d.arc((cx - 0.12 * w, top - 0.10 * h, cx + 0.12 * w, top + 0.16 * h), 180, 360, fill=255, width=lw)
    d.line((cx - 0.12 * w, top + 0.03 * h, cx - 0.12 * w, top + 0.11 * h), fill=255, width=lw)
    d.line((cx + 0.12 * w, top + 0.03 * h, cx + 0.12 * w, top + 0.11 * h), fill=255, width=lw)
    return m


def crack_mask(cx, top, h, seed=7):
    rng = np.random.default_rng(seed)
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    x, y = cx + 0.05 * h, top + 0.22 * h
    pts = [(x, y)]
    while y < top + 0.95 * h:
        y += rng.uniform(0.04, 0.09) * h
        x += rng.uniform(-0.07, 0.07) * h
        pts.append((x, y))
    d.line(pts, fill=255, width=max(2, int(0.018 * h)), joint="curve")
    # A side branch.
    bx, by = pts[3]
    d.line([(bx, by), (bx - 0.12 * h, by + 0.08 * h), (bx - 0.16 * h, by + 0.17 * h)], fill=255, width=max(1, int(0.01 * h)))
    return m


def comp(base, rgb, alpha):
    """Alpha-over an RGB float image (0..1) with an L alpha mask onto an RGBA float base."""
    a = (np.asarray(alpha, np.float32) / 255.0)[:, :, None]
    base[:, :, :3] = base[:, :, :3] * (1 - a) + rgb * a
    base[:, :, 3:4] = base[:, :, 3:4] * (1 - a) + a
    return base


def bevel(mask, light=(-1, -1), depth=6):
    """Fake chisel: light minus dark offset copies of a blurred mask."""
    b = mask.filter(ImageFilter.GaussianBlur(depth * S * 0.6))
    hi = ImageChops.offset(b, int(-light[0] * depth * S * 0.5), int(-light[1] * depth * S * 0.5))
    lo = ImageChops.offset(b, int(light[0] * depth * S * 0.5), int(light[1] * depth * S * 0.5))
    diff = (np.asarray(hi, np.float32) - np.asarray(lo, np.float32)) / 255.0
    return diff


def grain(seed, scale):
    rng = np.random.default_rng(seed)
    n = rng.random((H // scale + 2, W // scale + 2)).astype(np.float32)
    img = Image.fromarray((n * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)
    return np.asarray(img, np.float32) / 255.0


def main():
    base = np.zeros((H, W, 4), np.float32)
    cx = W / 2

    # Layout.
    bell_h = 300 * S
    bell_top = 40 * S
    line1_top = 330 * S
    line2_top = 470 * S
    f1 = font(150, 700)
    f2 = font(300, 900)

    the_ash = place_text("THE ASH", f1, 46, cx, line1_top)
    bell_word = place_text("BELL", f2, 70, cx, line2_top)
    words = ImageChops.lighter(the_ash, bell_word)
    bell = bell_mask(cx, bell_top, bell_h)
    crack = crack_mask(cx, bell_top, bell_h)
    crack = ImageChops.multiply(crack, bell)

    # Soot shadow under everything.
    shadow = ImageChops.lighter(words, bell).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(9 * S))
    shadow = ImageChops.offset(shadow, 0, int(8 * S))
    base = comp(base, np.zeros((H, W, 3), np.float32), Image.eval(shadow, lambda v: int(min(255, v * 1.0))))

    # Ember underglow behind the wordmark and from the crack.
    glow_src = ImageChops.lighter(bell_word.filter(ImageFilter.GaussianBlur(30 * S)), crack.filter(ImageFilter.GaussianBlur(22 * S)))
    ember = np.zeros((H, W, 3), np.float32)
    ember[:, :] = (1.0, 0.36, 0.08)
    base = comp(base, ember, Image.eval(glow_src, lambda v: int(min(255, v * 0.35))))

    # Bronze bell.
    bronze = gradient((0.78, 0.58, 0.32), (0.30, 0.17, 0.08), bell_top, bell_top + bell_h)
    g = grain(3, 3)[:, :, None]
    bronze = bronze * (0.82 + 0.3 * g)
    # Cast-metal volume: dark flanks, a bright vertical sheen left of centre.
    xs = (np.arange(W, dtype=np.float32) - cx) / (bell_h * 0.46)
    shade = np.clip(1.0 - 0.75 * np.abs(xs) ** 2.2, 0.15, 1.0) + 0.45 * np.exp(-((xs + 0.32) / 0.12) ** 2)
    bronze = bronze * shade[None, :, None]
    bv = bevel(bell, depth=10)[:, :, None]
    bronze = np.clip(bronze + bv * 0.55, 0, 1)
    base = comp(base, bronze, bell)
    hot = np.zeros((H, W, 3), np.float32)
    hot[:, :] = (1.0, 0.72, 0.35)
    base = comp(base, hot, crack)

    # Wordmark: bone at the top, brass at the foot, chiselled and pitted.
    metal = gradient((0.96, 0.90, 0.78), (0.74, 0.52, 0.27), line1_top, line2_top + 300 * S)
    pits = grain(11, 2)[:, :, None]
    metal = metal * (0.86 + 0.2 * pits)
    wb = bevel(words, depth=7)[:, :, None]
    metal = np.clip(metal + wb * 0.7, 0, 1)
    base = comp(base, metal, words)

    # Rule with a diamond and the tagline.
    d_rule = Image.new("L", (W, H), 0)
    dr = ImageDraw.Draw(d_rule)
    ry = 820 * S
    dr.line((cx - 760 * S, ry, cx - 40 * S, ry), fill=200, width=max(1, int(3 * S)))
    dr.line((cx + 40 * S, ry, cx + 760 * S, ry), fill=200, width=max(1, int(3 * S)))
    dr.polygon([(cx, ry - 16 * S), (cx + 16 * S, ry), (cx, ry + 16 * S), (cx - 16 * S, ry)], fill=230)
    tag = place_text("AN OCCULT WESTERN", font(52, 800), 30, cx, 856 * S)
    rule = ImageChops.lighter(d_rule, tag)
    brass = np.zeros((H, W, 3), np.float32)
    brass[:, :] = (0.92, 0.76, 0.50)
    rule_sh = ImageChops.offset(rule.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(4 * S)), 0, int(3 * S))
    base = comp(base, np.zeros((H, W, 3), np.float32), rule_sh)
    base = comp(base, brass, rule)

    # The layers were accumulated premultiplied; store straight alpha.
    a = np.clip(base[:, :, 3:4], 1e-4, 1)
    base[:, :, :3] = np.where(base[:, :, 3:4] > 1e-4, base[:, :, :3] / a, 0)
    out = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8), "RGBA")
    bbox = out.getbbox()
    if bbox:
        pad = int(24 * S)
        out = out.crop((max(0, bbox[0] - pad), max(0, bbox[1] - pad), min(W, bbox[2] + pad), min(H, bbox[3] + pad)))
    out.save(OUT)
    print("saved", OUT, out.size)


main()
