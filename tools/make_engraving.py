"""Seamless engraving tiles for the Colt (white = cut), 1024x512, drawn at 4x and shrunk."""
import math, os
from PIL import Image, ImageDraw
W, H, S = 1024, 512, 3
OUT = "assets/models/hero/engraving"
def canvas(): im = Image.new("L", (W * S, H * S)); return im, ImageDraw.Draw(im)
def stroke(d, pts, w0, w1=None):
    w1 = w0 if w1 is None else w1; n = len(pts)
    for off in (-W, 0, W):
        for i, (x, y) in enumerate(pts):
            r = (w0 + (w1 - w0) * i / max(1, n - 1)) * S / 2; d.ellipse(((x + off) * S - r, y * S - r, (x + off) * S + r, y * S + r), fill=255)
def poly(d, pts, f=255):
    for off in (-W, 0, W): d.polygon([((x + off) * S, y * S) for x, y in pts], fill=f)
def leaf(d, x, y, a, L, w):
    c, s = math.cos(a), math.sin(a); p = []
    for i in range(25): t = i / 24; q = w * math.sin(math.pi * t ** .8) * (1 + .18 * math.sin(t * 19)); p.append((t * L, q))
    p = p + [(u, -v) for u, v in p[::-1]]; poly(d, [(x + u * c - v * s, y + u * s + v * c) for u, v in p]); q = [(x + t / 20 * L * .85 * c, y + t / 20 * L * .85 * s) for t in range(21)]
    for off in (-W, 0, W): d.line([((u + off) * S, v * S) for u, v in q], fill=0, width=3 * S)
def border(d):
    for y in (26, 40, H - 40, H - 26): d.line((0, y * S, W * S, y * S), fill=255, width=(4 if y in (26, H - 26) else 2) * S)
    for k in range(64):
        for y in (33, H - 33): x = k * 16 + 8; d.ellipse(((x - 2.5) * S, (y - 2.5) * S, (x + 2.5) * S, (y + 2.5) * S), fill=255)
def save(im, n): im.resize((W, H), Image.LANCZOS).save(f"{OUT}/{n}.png")
# scrolls
im, d = canvas(); border(d)
for k in range(4):
    sg = 1 if k % 2 == 0 else -1; cx = 128 + k * 256; cy = H / 2 + sg * 18; pts = []
    for i in range(420):
        t = i / 419; a = math.pi * (0 if sg > 0 else 0) + t * math.tau * 2.1; r = 150 * (1 - t) ** .8 + 8; pts.append((cx - r * math.cos(a), cy - sg * r * math.sin(a) * .98))
    stroke(d, pts, 11, 5)
    for i in range(18, 330, 26):
        x, y = pts[i]; x2, y2 = pts[i + 4]; a = math.atan2(y2 - y, x2 - x); r = 1 - i / 420; leaf(d, x, y, a - sg * .75, 62 * r + 8, 12 * r + 3)
        if i % 52 == 18: leaf(d, x, y, a + sg * .8, 38 * r + 6, 9 * r + 2)
    x, y = pts[-1]; stroke(d, [(x, y)], 22); stroke(d, [(cx + 128 + t * 6 - 40, H / 2 + sg * math.sin(t / 14 * math.pi) * 60 + 0) for t in range(15)], 4, 3)
save(im, "scrolls")
# bells and rope
im, d = canvas(); border(d)
stroke(d, [(x, 96 + 26 * math.sin(x / W * math.tau * 4)) for x in range(0, W, 2)], 9)
for k in range(4):
    cx = 128 + k * 256 - 64; top = 118; prof = [(16, 0), (24, 10), (34, 34), (40, 90), (52, 140), (78, 184), (84, 200), (84, 212)]
    poly(d, [(cx - r, top + y + 20) for r, y in prof] + [(cx + r, top + y + 20) for r, y in prof[::-1]])
    for y, w in ((60, 34), (160, 60), (172, 66)): poly(d, [(cx - w, top + 20 + y), (cx + w, top + 20 + y), (cx + w, top + 25 + y), (cx - w, top + 25 + y)], 0)
    stroke(d, [(cx, top + 238), (cx, top + 246)], 34); stroke(d, [(cx + 18 * math.cos(a / 20 * math.tau), top + 6 + 18 * math.sin(a / 20 * math.tau)) for a in range(21)], 7)
    x = cx + 128; [leaf(d, x, 300, a, 74, 15) for a in (-1.57, -.75, -2.39, .1, 3.04)]; stroke(d, [(x, 300 + t * 6) for t in range(16)], 6, 3)
save(im, "bells")
# thorns: twisted barbed wire over a dead rose
im, d = canvas(); border(d)
for ph in (0, math.pi): stroke(d, [(x, H / 2 + 20 * math.sin(x / W * math.tau * 8 + ph)) for x in range(0, W, 2)], 8)
for k in range(4):
    x = k * 256 + 64
    for a in (.9, 2.2, 4.0, 5.4): stroke(d, [(x + math.cos(a) * t * 7, H / 2 + math.sin(a) * t * 9) for t in range(13)], 9, 1)
    stroke(d, [(x + 11 * math.cos(q / 12 * math.tau), H / 2 + 26 * math.sin(q / 12 * math.tau)) for q in range(13)], 7)
    cx = x + 128
    for sg in (-1, 1):
        cy = H / 2 + sg * 112
        for ring, n, L in ((40, 7, 34), (22, 5, 28)):
            for q in range(n): a = q / n * math.tau + ring; leaf(d, cx + math.cos(a) * ring * .4, cy + math.sin(a) * ring * .4, a, L + ring * .35, 13)
        stroke(d, [(cx + (2 + t * .45) * math.cos(t * .5), cy + (2 + t * .45) * math.sin(t * .5)) for t in range(30)], 4)
        stroke(d, [(cx, cy - sg * (44 + t * 5)) for t in range(9)], 5)
save(im, "thorns")
