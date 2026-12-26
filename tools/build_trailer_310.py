"""The Ash Bell 3.1 trailer: 60 FPS, cut to the beat of its own cue, every shot recorded in the game.

    python tools/build_trailer_310.py            render everything
    python tools/build_trailer_310.py still 27.2 41  write single frames to look at

Shots come from review/scripts/shoot31.sh (tools/trailer2.gd). The cut list lives in tools/trailer/cut_310.json.
"""
import json, math, subprocess, sys, os
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT.parent / "ashbell_build" / "trailer"
SHOTS = BUILD / "shots310"          # every shot recorded again for this version
OLD = BUILD / "shots300"
WORK = BUILD / "work310"
WORK.mkdir(parents=True, exist_ok=True)
W, H, FPS = 1920, 1080, 60
BAR = 132
CIN = str(ROOT / "assets/fonts/Cinzel.ttf")
CUT = json.loads((ROOT / "tools/trailer/cut_310.json").read_text(encoding="utf8"))
CLIPS, TITLES, LENGTH = CUT["clips"], CUT["titles"], CUT["length"]


def reel(shot):
    return SHOTS if (SHOTS / f"{shot}.avi").exists() else OLD


def roll(shot):
    for line in (reel(shot) / f"{shot}.log").read_text(errors="ignore").splitlines():
        if "ROLL frame" in line:
            return int(line.split()[-1]) / FPS
    raise SystemExit("no roll in " + shot)


# ------------------------------------------------------------------ picture tools

def smooth(x):
    x = min(1.0, max(0.0, x))
    return x * x * (3 - 2 * x)


def noise_plate(seed, scales=((6, 1.0), (14, .55), (34, .3), (90, .16))):
    """Soft fractal noise 0..1 at half size; the shape everything here burns away along."""
    r = np.random.default_rng(seed)
    out = np.zeros((H // 2, W // 2), np.float32)
    for n, a in scales:
        im = Image.fromarray((r.random((n * 9 // 16 + 2, n)) * 255).astype(np.uint8))
        out += np.asarray(im.resize((W // 2, H // 2), Image.BICUBIC), np.float32) / 255 * a
    out -= out.min()
    order = np.argsort(np.argsort(out.ravel())).reshape(out.shape)   # flat histogram: even burn speed
    return (order / order.size).astype(np.float32)


def up(a):
    return np.asarray(Image.fromarray((a * 255).clip(0, 255).astype(np.uint8)).resize((W, H), Image.BILINEAR), np.float32) / 255


yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
_r = np.sqrt(((xx - W / 2) / (W * .62)) ** 2 + ((yy - H / 2) / (H * .66)) ** 2)
VIG = (1 - 0.42 * np.clip(_r - 0.35, 0, 1) ** 1.6)[..., None].astype(np.float32)
_g = np.random.default_rng(9)
GRAIN = [(np.asarray(Image.fromarray((_g.normal(128, 26, (H, W))).clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.6)), np.float32) - 128)[..., None] * .16 for _ in range(6)]
PLATES = [noise_plate(s) for s in (3, 11, 29)]
FIRE_IN, FIRE_OUT = np.array([255, 214, 130], np.float32), np.array([255, 78, 14], np.float32)

# Embers that drift over the whole film, thickest on the hits.
_e = np.random.default_rng(77)
EMB = [dict(x=_e.random() * W, y=_e.random() * H, v=60 + _e.random() * 190, d=_e.random() * 80 - 40, p=_e.random() * 6.3,
            s=1.0 + _e.random() ** 3 * 5.5, a=.25 + _e.random() * .75) for _ in range(150)]
_dots = {}


def dot(rad):
    k = max(2, int(rad * 2))
    if k not in _dots:
        n = k * 6 + 1
        g = np.mgrid[0:n, 0:n] - n // 2
        d = np.sqrt((g ** 2).sum(0)) / k
        v = np.clip(1.2 - d, 0, 1) + .35 * np.exp(-(d * .9) ** 2)
        _dots[k] = (v[..., None] * np.array([255, 128, 38], np.float32)).astype(np.float32)
    return _dots[k]


def embers(f, t, amount):
    if amount <= 0:
        return
    for e in EMB[:int(len(EMB) * min(1, amount))]:
        x = int((e["x"] + e["d"] * t + 38 * math.sin(t * 1.3 + e["p"])) % (W + 80)) - 40
        y = int((e["y"] - e["v"] * t) % (H + 80)) - 40
        g = dot(e["s"])
        n = g.shape[0]
        x0, y0, x1, y1 = max(0, x), max(0, y), min(W, x + n), min(H, y + n)
        if x1 > x0 and y1 > y0:
            fl = e["a"] * (.6 + .4 * math.sin(t * 9 + e["p"] * 5))
            f[y0:y1, x0:x1] += g[y0 - y:y1 - y, x0 - x:x1 - x] * fl


def burn(a, b, k, plate):
    """a burns away to b: a ragged edge of fire travelling over the frame."""
    n = up(PLATES[plate % 3])
    edge = k * 1.24 - .12
    m = np.clip((edge - n) / .02, 0, 1)[..., None]
    hot = np.exp(-((n - edge) / .018) ** 2)[..., None]
    warm = np.exp(-((n - edge) / .06) ** 2)[..., None]
    char = (1 - .75 * np.clip(1 - np.abs(n - edge - .07) / .07, 0, 1))[..., None]
    return a * (1 - m) * char + b * m + FIRE_IN * hot * 1.1 + FIRE_OUT * warm * .8


def shift_blur(f, px, axis):
    """Directional motion blur, cheap: average of a few rolls."""
    n = 9
    o = np.zeros_like(f)
    for i in range(n):
        o += np.roll(f, int((i / (n - 1) - .5) * px), axis)
    return o / n


def zoomed(f8, z, dx=0.0, dy=0.0, rot=0.0):
    if abs(z - 1) < .0008 and abs(dx) < .4 and abs(dy) < .4 and abs(rot) < 1e-4:
        return f8
    c, s = math.cos(rot) / z, math.sin(rot) / z
    cx, cy = W / 2, H / 2
    return np.asarray(Image.fromarray(f8).transform((W, H), Image.AFFINE,
        (c, s, cx - c * (cx + dx) - s * (cy + dy), -s, c, cy + s * (cx + dx) - c * (cy + dy)), Image.BILINEAR))


def grade(f):
    f = f / 255
    l = f.clip(0, 1) @ np.array([.3, .59, .11], np.float32)
    # Cold shade, warm lamplight, an S for contrast.
    c = f.clip(0, 1)      # the curve turns back on itself above white
    f = c * c * (3 - 2 * c) * .42 + f * .62
    l = l[..., None]
    f += (1 - l) ** 3 * np.array([-.006, .0, .014], np.float32) + l ** 2 * np.array([.05, .012, -.04], np.float32)
    return f * 255


def bloom(f):
    im = Image.fromarray(f.clip(0, 255).astype(np.uint8)).resize((W // 6, H // 6), Image.BOX)
    a = np.asarray(im, np.float32)
    a = np.clip(a - 150, 0, None) * 1.6
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    s = np.asarray(im.filter(ImageFilter.GaussianBlur(5)).resize((W, H), Image.BILINEAR), np.float32)
    # A faint anamorphic streak off the brightest lamps.
    st = np.asarray(im.filter(ImageFilter.BoxBlur((46, 1))).resize((W, H), Image.BILINEAR), np.float32)
    return f + s * .30 + st * np.array([.16, .20, .34], np.float32)


# ------------------------------------------------------------------ titles

def text_mask(text, size, track, y, kicker="", ksize=26):
    im = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(im)

    def line(s, sz, tr, yy):
        f = ImageFont.truetype(CIN, sz)
        try:
            f.set_variation_by_axes([700])
        except Exception:
            pass
        w = sum(d.textlength(c, font=f) for c in s) + tr * (len(s) - 1)
        x = (W - w) / 2
        for c in s:
            d.text((x, yy), c, font=f, fill=255, anchor="ls")
            x += d.textlength(c, font=f) + tr
        return w
    if kicker:
        line(kicker, ksize, ksize * .55, y - size * .98)
    line(text, size, track, y)
    return im


def draw_title(f, T, t):
    k = t - T["at"]
    n = T["for"]
    if k < 0 or k > n:
        return f
    size = T.get("size", 104)
    grow = 1 + .045 * k / n
    slam = T.get("slam", False)
    if slam:
        grow *= 1 + .55 * max(0, 1 - k / .16) ** 2
    key = (T["text"], T.get("kicker", ""), size)
    if key not in draw_title.cache:
        draw_title.cache[key] = text_mask(T["text"], size, size * T.get("track", .16), T.get("y", 600), T.get("kicker", ""))
    im = draw_title.cache[key]
    c = 1 / grow
    m = np.asarray(im.transform((W, H), Image.AFFINE, (c, 0, W / 2 * (1 - c), 0, c, (T.get("y", 600) - size * .3) * (1 - c)), Image.BICUBIC), np.float32) / 255
    noise = up(PLATES[len(T["text"]) % 3])
    a = 1.0 if slam else smooth(k / .5)
    if not slam:
        a = np.clip((k / .55 * 1.3 - noise) / .12, 0, 1)
    out = (n - k) / .45
    hot = 0
    if out < 1 and not T.get("hold"):
        e = (1 - out) * 1.24 - .12
        a = a * np.clip((noise - e) / .03, 0, 1)
        hot = np.exp(-((noise - e) / .05) ** 2) * m
    g = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).resize((W // 4, H // 4), Image.BOX).filter(ImageFilter.GaussianBlur(9)).resize((W, H), Image.BILINEAR), np.float32) / 255
    ma = (m * a)[..., None]
    grad = np.clip((yy - (T.get("y", 600) - size)) / size, 0, 1)[..., None]
    col = np.array([255, 243, 220], np.float32) * (1 - grad) + np.array([226, 166, 92], np.float32) * grad
    sweep = np.exp(-(((xx - yy * .4) - (-300 + 2700 * k / n)) / 120) ** 2)[..., None]
    if T.get("back"):       # over fire: pull the whole foot of the frame down first
        band = np.exp(-((yy - (T.get("y", 600) - size * .35)) / (size * 1.25)) ** 2)[..., None]
        f = f * (1 - T["back"] * band * smooth(k / .1) * smooth((n - k) / .4))
    f = f * (1 - (np.clip(g * 1.5, 0, 1) * .55)[..., None] * (1.0 if np.isscalar(a) else a[..., None]))
    f = f * (1 - ma) + (col + sweep * 90) * ma
    f = f + (g[..., None] * FIRE_OUT * (.55 + .5 * max(0, 1 - k / .5)) * (a if np.isscalar(a) else a[..., None]))
    if not np.isscalar(hot):
        f = f + hot[..., None] * FIRE_IN * 1.6
    return f


draw_title.cache = {}


# ------------------------------------------------------------------ clips

class Reader:
    """Frames of one clip in order, with its own speed; `ramp` = [[clip second, speed], ...]."""

    def __init__(self, c, start):
        self.c = c
        self.src0 = roll(c["shot"]) + c["in"]
        self.n = -1
        self.f = None
        s = self.src(start)
        self.base = s
        self.p = subprocess.Popen(["ffmpeg", "-loglevel", "quiet", "-ss", f"{s:.4f}", "-i", str(reel(c["shot"]) / (c["shot"] + ".avi")),
            "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-"], stdout=subprocess.PIPE, bufsize=W * H * 3 * 2)

    def src(self, t):
        r = self.c.get("ramp")
        if not r:
            return self.src0 + t * self.c.get("speed", 1.0)
        out, last, sp = 0.0, 0.0, r[0][1]
        for at, s in r:
            if t <= at:
                break
            out += (at - last) * sp
            last, sp = at, s
        return self.src0 + out + (t - last) * sp

    def at(self, t):
        want = int(round((self.src(t) - self.base) * FPS))
        while self.n < want:
            b = self.p.stdout.read(W * H * 3)
            if len(b) < W * H * 3:
                break
            self.n += 1
            self.f = np.frombuffer(b, np.uint8).reshape(H, W, 3)
        return self.f if self.f is not None else np.zeros((H, W, 3), np.uint8)

    def close(self):
        self.p.stdout.close()
        self.p.kill()
        self.p.wait()


def clip_frame(rd, i, t):
    c = CLIPS[i]
    k = t - c["at"]
    if c.get("black"):
        return np.zeros((H, W, 3), np.uint8)
    if i not in rd:
        rd[i] = Reader(c, max(0.0, k))
    f = rd[i].at(max(0.0, k))
    n = c["end"] - c["at"]
    z = c.get("z0", 1.0) + (c.get("z1", 1.05) - c.get("z0", 1.0)) * (k / n)
    hit = 0.0
    for h in [0.0] * bool(c.get("hit")) + c.get("hits", []):
        if k >= h:
            hit = max(hit, math.exp(-(k - h) * 7.5) * c.get("force", 1.0))
    if c.get("in_fx") == "punch":
        z *= 1 + .30 * max(0, 1 - k / .22) ** 2
    z *= 1 + .055 * hit
    sh = hit * 15 + c.get("shake", 0)
    f = zoomed(f, max(1.0, z) + sh * .0012, sh * math.sin(t * 71), sh * math.cos(t * 57), sh * .00045 * math.sin(t * 43))
    if hit > .12:
        q = int(hit * 11)
        f = f.copy()
        f[..., 0] = np.roll(f[..., 0], q, 1)
        f[..., 2] = np.roll(f[..., 2], -q, 1)
    g = c.get("gain", 1.0)
    return f if g == 1.0 else (f.astype(np.float32) * g).clip(0, 255).astype(np.uint8)


def frame(rd, t):
    i = max(j for j, c in enumerate(CLIPS) if c["at"] <= t + 1e-6)
    c = CLIPS[i]
    k = t - c["at"]
    f = clip_frame(rd, i, t).astype(np.float32)
    fx, d = c.get("in_fx", "cut"), c.get("d", .3)
    if i and k < d and fx in ("burn", "whip", "whipr", "fade", "whipu"):
        p = k / d
        a = clip_frame(rd, i - 1, t).astype(np.float32)
        if fx == "burn":
            f = burn(a, f, p, i)
        elif fx == "fade":
            f = a * (1 - smooth(p)) + f * smooth(p)
        else:
            ax = 0 if fx == "whipu" else 1
            L = H if ax == 0 else W
            e = p * p * p * (p * (p * 6 - 15) + 10)
            sgn = -1 if fx == "whipr" else 1
            v = math.sin(p * math.pi) * 520
            both = np.concatenate([a, f] if sgn > 0 else [f, a], ax)
            o = int(e * L) if sgn > 0 else int((1 - e) * L)
            f = both[o:o + L] if ax == 0 else both[:, o:o + L]
            f = shift_blur(f, v, ax)
    if fx == "black" and k < d:
        f = f * smooth(k / d)
    f = bloom(grade(f))
    if fx in ("flash", "punch"):
        w = c.get("w", .85) * math.exp(-k * 13)
        f = f * (1 - .35 * w) + np.array([255, 232, 196], np.float32) * w
    out = c.get("out")
    if out and c["end"] - t < out:
        f = f * smooth((c["end"] - t) / out)
    f = f * VIG
    hot = c.get("embers", .22) + (.6 * math.exp(-k * 3) if c.get("hit") else 0)
    embers(f, t, hot)
    for T in TITLES:
        f = draw_title(f, T, t)
    if CUT.get("logo") and CUT["logo"]["at"] <= t < CUT["logo"]["off"]:
        f = end_card(f, t - CUT["logo"]["at"])
    f = f + GRAIN[int(t * 24) % 6] * (.6 + .4 * (f.mean() < 90))
    f[:BAR] = 0
    f[H - BAR:] = 0
    return f.clip(0, 255).astype(np.uint8)


def end_card(f, k):
    if not hasattr(end_card, "logo"):
        im = Image.open(ROOT / "assets/brand/the_ash_bell_logo.png").convert("RGBA")
        s = min(900 / im.width, 430 / im.height)
        im = im.resize((int(im.width * s), int(im.height * s)), Image.LANCZOS)
        can = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        can.alpha_composite(im, ((W - im.width) // 2, BAR + 46))
        end_card.logo = can
        end_card.tx = text_mask(CUT["logo"]["line"], 40, 11, 742)
        end_card.t2 = text_mask(CUT["logo"]["line2"], 25, 9, 806)
        end_card.t3 = text_mask("BLIND DRAGON STUDIOS", 22, 13, 884)
    z = 1 + .5 * max(0, 1 - k / .15) ** 2 + .02 * k / 6
    c = 1 / z
    L = np.asarray(end_card.logo.transform((W, H), Image.AFFINE, (c, 0, W / 2 * (1 - c), 0, c, 400 * (1 - c)), Image.BICUBIC), np.float32)
    a = L[..., 3:] / 255
    g = np.asarray(Image.fromarray(L[..., 3].astype(np.uint8)).resize((W // 8, H // 8), Image.BOX).filter(ImageFilter.GaussianBlur(9)).resize((W, H), Image.BILINEAR), np.float32)[..., None] / 255
    f = f * (1 - .5 * min(1, k / .3)) + g * FIRE_OUT * (.42 + 1.5 * math.exp(-k * 4) + .08 * math.sin(k * 5))
    sweep = np.exp(-(((xx - yy * .4) - (-500 + 1500 * (k - .5))) / 150) ** 2)[..., None]
    f = f * (1 - a) + (L[..., :3] * (1 + .9 * sweep)) * a
    for im, col, at in ((end_card.tx, (246, 222, 176), .7), (end_card.t2, (226, 150, 84), 1.25), (end_card.t3, (190, 176, 156), 1.8)):
        m = np.asarray(im, np.float32)[..., None] / 255 * smooth((k - at) / .6)
        f = f * (1 - m) + np.array(col, np.float32) * m
    return f


def chunk(job):
    n, a, b = job
    out = WORK / f"part_{n:02d}.mp4"
    p = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
        "-c:v", "libx264", "-preset", "medium", "-crf", "15", "-pix_fmt", "yuv420p", str(out)], stdin=subprocess.PIPE)
    rd = {}
    for q in range(a, b):
        t = q / FPS
        p.stdin.write(frame(rd, t).tobytes())
        for i in [i for i in rd if CLIPS[i]["end"] + 1.2 < t]:
            rd.pop(i).close()
    p.stdin.close()
    p.wait()
    for r in rd.values():
        r.close()
    return str(out)


def picture(only=None):
    total = int(LENGTH * FPS)
    parts = 12
    jobs = [(n, total * n // parts, total * (n + 1) // parts) for n in range(parts)]
    with ProcessPoolExecutor(6) as ex:
        list(ex.map(chunk, [j for j in jobs if only is None or j[0] in only]))
    files = [str(WORK / f"part_{n:02d}.mp4") for n in range(parts)]
    (WORK / "list.txt").write_text("".join(f"file '{f}'\n" for f in files).replace("\\", "/"))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", str(WORK / "list.txt"), "-c", "copy", str(WORK / "picture.mp4")], check=True)


# ------------------------------------------------------------------ sound

def batches():
    """The one-shots go down forty at a time first: all of them in one command is longer than Windows allows."""
    rows = CUT["audio"]
    keep = [x for x in rows if len(x) > 3 and x[3].get("bus") in ("voice", "music")]
    hits = [x for x in rows if x not in keep]
    for k in range(0, len(hits), 40):
        out = WORK / f"hits_{k // 40}.wav"
        lay(hits[k:k + 40], out)
        keep.append([str(out), 0.0, 0.0])
    return keep


def lay(rows, only=None):
    """`audio` rows: [file, at, gain dB, {from, for, in, out, rate, low, duck}]. Speech ducks the music."""
    inp, fc, beds, voices, hits = [], [], [], [], []
    for n, (f, at, db, *o) in enumerate(rows):
        o = o[0] if o else {}
        path = Path(f) if Path(f).is_absolute() else ROOT / "audio" / f
        if not path.exists():
            raise SystemExit(f"missing {path}")
        inp += ["-i", str(path)]
        c = f"[{n}:a]aformat=sample_rates=48000:channel_layouts=stereo"
        if "from" in o or "for" in o:
            c += f",atrim=start={o.get('from', 0)}" + (f":duration={o['for']}" if "for" in o else "") + ",asetpts=PTS-STARTPTS"
        if "rate" in o:
            c += f",asetrate={int(48000 * o['rate'])},aresample=48000"
        if "low" in o:
            c += f",lowpass=f={o['low']}"
        if "high" in o:
            c += f",highpass=f={o['high']}"
        if "in" in o:
            c += f",afade=t=in:d={o['in']}"
        if "out" in o:
            c += f",afade=t=out:st={o['for'] - o['out']}:d={o['out']}"
        if o.get("room"):
            c += ",aecho=0.8:0.5:60|110:0.25|0.16"
        ms = int(at * 1000)
        c += f",volume={db}dB,adelay={ms}|{ms},apad[a{n}]"
        fc.append(c)
        {"voice": voices, "music": beds}.get(o.get("bus"), hits).append(f"[a{n}]")
    T = f"atrim=0:{LENGTH}"
    if only:
        fc.append("".join(hits) + f"amix=inputs={len(hits)}:normalize=0,{T}[out]")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *inp, "-filter_complex", ";".join(fc), "-map", "[out]", "-ar", "48000", "-c:a", "pcm_f32le", str(only)], check=True)
        return
    fc.append("".join(voices) + f"amix=inputs={len(voices)}:normalize=0,{T},asplit[vo][key]")
    fc.append("".join(beds) + f"amix=inputs={len(beds)}:normalize=0,{T}[bed]")
    fc.append("[bed][key]sidechaincompress=threshold=0.03:ratio=5:attack=20:release=350[bedd]")
    fc.append("".join(hits) + f"amix=inputs={len(hits)}:normalize=0,{T}[fx]")
    fc.append(f"[bedd][vo][fx]amix=inputs=3:normalize=0,{T}[out]")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *inp, "-filter_complex", ";".join(fc), "-map", "[out]", "-ar", "48000", "-c:a", "pcm_f32le", str(WORK / "raw.wav")], check=True)
    # One gain for the whole film and a limiter on top: the quiet before the shot stays quiet.
    gain = 0.0
    for _ in range(4):
        fx = f"volume={gain:.2f}dB,alimiter=limit=0.87:attack=3:release=80:level=disabled"
        e = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(WORK / "raw.wav"), "-af", fx + ",ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr
        gain += -14.5 - float(e.rsplit("I:", 1)[1].split("LUFS")[0])
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(WORK / "raw.wav"), "-af", fx, "-c:a", "pcm_s16le", str(WORK / "mix.wav")], check=True)


def sound():
    lay(batches())


def mux():
    out = BUILD / "the-ash-bell-trailer-3.1.mp4"
    web = BUILD / "the-ash-bell-trailer-3.1-web.mp4"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(WORK / "picture.mp4"), "-i", str(WORK / "mix.wav"), "-c:v", "copy", "-c:a", "aac", "-b:a", "256k", "-shortest", "-movflags", "+faststart", str(out)], check=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(out), "-c:v", "libx264", "-preset", "slow", "-crf", "24", "-maxrate", "5200k", "-bufsize", "10400k", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart", str(web)], check=True)
    print(out, out.stat().st_size >> 20, "MB;", web.stat().st_size >> 20, "MB")


if __name__ == "__main__":
    a = sys.argv[1:]
    if a and a[0] == "still":
        for t in a[1:]:
            Image.fromarray(frame({}, float(t))).save(WORK / f"still_{float(t):06.2f}.jpg", quality=88)
    elif a and a[0] == "parts":        # redo some of the twelve pieces after a small change
        picture({int(n) for n in a[1:]}); sound(); mux()
    elif a == ["sound"]:
        sound(); mux()
    else:
        picture(); sound(); mux()
