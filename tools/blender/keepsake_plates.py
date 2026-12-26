"""The flat pictures on Eli's finds: photograph, poster, watch dial, engravings. Run before build_keepsakes.py:
  python -I tools/blender/keepsake_plates.py <project_dir> <downloads: woman.jpg man.jpg lad.jpg hand.ttf> <out dir>
Portraits: three anonymous plates in the public domain (see ASSET_CREDITS.md). Hand: La Belle Aurore, OFL."""
import sys, os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageOps, ImageChops
W, WOMAN, MAN, LAD, HAND, OUT = sys.argv[1:7]
F = lambda n, s: ImageFont.truetype(HAND if n == "hand" else os.path.join(W, "assets/fonts", n), s)
rng = np.random.default_rng(7); random.seed(7)


def paper(w, h, base=(214, 192, 152), stain=.16, seed=1):
    """Old card: mottled, darker at the edges, foxed."""
    r = np.random.default_rng(seed); a = np.ones((h, w))
    for s, k in ((4, .5), (12, .3), (50, .15), (200, .06)):
        n = Image.fromarray((r.random((max(2, h * s // 800 + 2), max(2, w * s // 800 + 2))) * 255).astype("uint8")).resize((w, h), Image.BICUBIC); a += (np.asarray(n) / 255 - .5) * k * stain * 2.4
    y, x = np.mgrid[0:h, 0:w]; e = np.minimum(np.minimum(x, w - x) / w, np.minimum(y, h - y) / h); a -= .34 * np.exp(-e * 22)
    im = np.clip(np.array(base)[None, None] * a[..., None], 0, 255); im[..., 2] *= np.clip(.75 + .25 * a, 0, 1)
    p = Image.fromarray(im.astype("uint8")); d = ImageDraw.Draw(p, "RGBA")
    for _ in range(70): X, Y, R = r.integers(w), r.integers(h), r.integers(1, 6); d.ellipse((X - R, Y - R, X + R, Y + R), fill=(120, 74, 30, int(r.integers(20, 80))))
    return p


def ink(im, at, text, font, fill=(38, 26, 20), rot=0, alpha=225, anchor="mm", spread=0):
    l = Image.new("L", im.size, 0); ImageDraw.Draw(l).text(at, text, font=font, fill=alpha, anchor=anchor, align="center", spacing=8)
    if rot: l = l.rotate(rot, center=at, resample=Image.BICUBIC)
    n = Image.fromarray((rng.random((im.size[1] // 3 + 1, im.size[0] // 3 + 1)) * 90 + 165).astype("uint8")).resize(im.size)
    im.paste(Image.new("RGB", im.size, fill), (0, 0), ImageChops.multiply(l, n)); return im


def sepia(g, lo=(44, 28, 18), mid=(150, 112, 74), hi=(236, 214, 176)): return ImageOps.colorize(ImageOps.autocontrast(g, cutoff=1), lo, hi, mid)
save = lambda im, n: im.convert("RGB").save(os.path.join(OUT, n), quality=93)

# Cabinet card, 4 1/4 x 6 1/2 in: front and back side by side.
c = Image.new("RGB", (1360, 1024)); f = paper(680, 1024, (196, 168, 122), .10, 3)
w = Image.open(WOMAN).convert("L").crop((40, 60, 920, 1180)).resize((600, 764), Image.LANCZOS); f.paste(sepia(w), (40, 44)); d = ImageDraw.Draw(f)
d.rectangle((38, 42, 641, 809), outline=(120, 86, 40), width=3); f = ink(f, (340, 868), "Delacroix & Son", F("Cinzel.ttf", 46), (110, 74, 28)); f = ink(f, (340, 920), "PHOTOGRAPHIC ARTISTS   ·   SALTWELL", F("Cinzel.ttf", 20), (110, 74, 28))
c.paste(f, (0, 0)); b = paper(680, 1024, (206, 184, 144), .2, 4)
for i, t in enumerate(("Ada, the 14th of June.", "Six years wed,", "and she is 31 today", "and not a day more,", "she says.")): b = ink(b, (340, 190 + i * 112), t, F("hand", 66), (40, 28, 52), 2.0, 245)
for i, t in enumerate(("So I never forget it,", "nor the safe.")): b = ink(b, (350, 790 + i * 80), t, F("hand", 58), (40, 28, 52), 2.0, 245); c.paste(b, (680, 0)); save(Image.eval(c, lambda v: int(v * .84)), "photo.jpg")

# Wanted poster: front and back.
c = Image.new("RGB", (1440, 1080)); f = paper(720, 1080, (206, 176, 122), .28, 9)
f = ink(f, (360, 96), "WANTED", F("Rye-Regular.ttf", 128)); f = ink(f, (360, 196), "FOR THE SALE OF ONE MULE TO THREE MEN", F("Cinzel.ttf", 28))
m = Image.open(MAN).convert("L").crop((225, 245, 755, 945)).resize((380, 502), Image.LANCZOS); m = ImageOps.posterize(ImageOps.autocontrast(m, cutoff=2).filter(ImageFilter.UnsharpMask(4, 160)), 3); f.paste(ImageOps.colorize(m, (40, 28, 20), (204, 174, 122)), (170, 236)); ImageDraw.Draw(f).rectangle((166, 232, 554, 742), outline=(46, 32, 22), width=5)
f = ink(f, (360, 800), "SILAS CROOK", F("Rye-Regular.ttf", 74)); f = ink(f, (360, 862), "Height five foot ten. Soft spoken. Good teeth.", F("Cormorant-Italic.ttf", 34)); f = ink(f, (360, 944), "$15 REWARD", F("Rye-Regular.ttf", 88)); f = ink(f, (360, 1018), "APPLY TO THE SHERIFF, RED HOLLOW", F("Cinzel.ttf", 26))
c.paste(f, (0, 0)); b = paper(720, 1080, (198, 168, 116), .3, 10)
for i, t in enumerate(("Took him in at Dry Creek.", "He sold me the mule on", "the road back.")): b = ink(b, (360, 400 + i * 96), t, F("hand", 64), (50, 38, 34), -3)
c.paste(b, (720, 0)); save(Image.eval(c, lambda v: int(v * .84)), "poster.jpg")

# Watch dial, stopped at ten past three; the hands are modelled.
d0 = Image.new("RGB", (1024, 1024), (226, 218, 198)); d = ImageDraw.Draw(d0)
for i in range(60):
    a = math.tau * i / 60; r0, r1 = 478, (446 if i % 5 == 0 else 462); d.line([(512 + math.sin(a) * r, 512 - math.cos(a) * r) for r in (r0, r1)], fill=(30, 24, 20), width=9 if i % 5 == 0 else 4)
d.ellipse((30, 30, 994, 994), outline=(30, 24, 20), width=4)
for i, t in enumerate("XII I II III IIII V VI VII VIII IX X XI".split()):
    a = math.tau * i / 12; l = Image.new("L", (260, 260), 0); ImageDraw.Draw(l).text((130, 130), t, font=F("Cinzel.ttf", 92), fill=255, anchor="mm"); l = l.rotate(-i * 30, resample=Image.BICUBIC); d0.paste((28, 22, 18), (int(512 + math.sin(a) * 374) - 130, int(512 - math.cos(a) * 374) - 130), l)
d = ImageDraw.Draw(d0); d.ellipse((412, 590, 612, 790), outline=(60, 50, 40), width=4)
for i in range(12): a = math.tau * i / 12; d.line([(512 + math.sin(a) * r, 690 - math.cos(a) * r) for r in (96, 82)], fill=(60, 50, 40), width=4)
d.text((512, 330), "No. 3177", font=F("Cinzel.ttf", 34), fill=(40, 32, 26), anchor="mm")
save(d0.filter(ImageFilter.GaussianBlur(.7)), "watch_dial.jpg")


def metal(w, h, rgb, seed=2):
    im = paper(w, h, rgb, .10, seed); d = ImageDraw.Draw(im, "RGBA")
    for _ in range(260): x, y = random.randrange(w), random.randrange(h); a = random.uniform(0, 6.3); l = random.randrange(8, 90); d.line((x, y, x + math.cos(a) * l, y + math.sin(a) * l), fill=(255, 255, 255, 22) if random.random() < .5 else (0, 0, 0, 26), width=1)
    return im
def cut(im, at, t, font, rot=0):      # engraved: a light lip under a dark groove
    im = ink(im, (at[0] + 2, at[1] + 2), t, font, (255, 240, 205), rot, 120); return ink(im, at, t, font, (34, 20, 8), rot, 245)
l = metal(1024, 1024, (196, 148, 74)); l = cut(l, (512, 330), "To Thomas", F("Cormorant-Italic.ttf", 120)); l = cut(l, (512, 460), "from your brother", F("Cormorant-Italic.ttf", 92)); l = cut(l, (512, 570), "in the bell trade", F("Cormorant-Italic.ttf", 92)); l = cut(l, (512, 720), "KEEP BETTER TIME", F("Cinzel.ttf", 54)); save(l, "watch_lid.jpg")
t = metal(1024, 512, (188, 140, 72), 5); g = t.crop((0, 0, 512, 512)); g = cut(g, (256, 150), "TOLLAND", F("Cinzel.ttf", 84)); g = cut(g, (256, 226), "MINING COMPANY", F("Cinzel.ttf", 42)); g = cut(g, (256, 350), "114", F("Cinzel.ttf", 150)); t.paste(g, (0, 0))
g = t.crop((512, 0, 1024, 512)); g = cut(g, (256, 200), "tell Ruth", F("hand", 104), 6); g = cut(g, (256, 320), "it was quick", F("hand", 88), 5); t.paste(g, (512, 0)); save(t, "tag.jpg")
r = metal(2048, 128, (214, 164, 78), 6); r = cut(r, (1024, 62), "R.T.  to  L.T.    ·    TILL THE BELL    ·    1884", F("Cinzel.ttf", 74)); save(r, "ring.jpg")
s = metal(1024, 512, (214, 208, 192), 8); g = s.crop((0, 0, 512, 512)); g = cut(g, (256, 188), "DEPUTY", F("Rye-Regular.ttf", 62)); g = cut(g, (256, 270), "RED HOLLOW", F("Cinzel.ttf", 30)); s.paste(g, (0, 0)); g = s.crop((512, 0, 1024, 512)); g = cut(g, (256, 256), "borrowed.\ngive it\nback.", F("hand", 50), 4); s.paste(g, (512, 0)); save(s, "star.jpg")
o = Image.new("RGB", (1024, 512), (70, 40, 34)); p = Image.open(LAD).convert("L").crop((290, 190, 680, 660)).resize((512, 617), Image.LANCZOS).crop((0, 20, 512, 532)); o.paste(sepia(p), (0, 0)); h = metal(512, 512, (196, 150, 80), 9); h = cut(h, (256, 200), "Come home", F("Cormorant-Italic.ttf", 84)); h = cut(h, (256, 290), "either way", F("Cormorant-Italic.ttf", 84)); o.paste(h, (512, 0)); save(o, "locket.jpg")
k = Image.new("RGB", (1024, 1024), (222, 210, 182)); d = ImageDraw.Draw(k)
for i in range(72): a = math.tau * i / 72; d.line([(512 + math.sin(a) * q, 512 - math.cos(a) * q) for q in (480, 440 if i % 9 == 0 else 460)], fill=(40, 30, 22), width=6 if i % 9 == 0 else 3)
for i in range(16):
    a = math.tau * i / 16; R = 330 if i % 4 == 0 else (250 if i % 2 == 0 else 170); q = .09 if i % 4 == 0 else .10
    for sg, col in ((-1, (44, 34, 26)), (1, (168, 134, 84))): d.polygon([(512, 512), (512 + math.sin(a + sg * q * 2) * 90, 512 - math.cos(a + sg * q * 2) * 90), (512 + math.sin(a) * R, 512 - math.cos(a) * R)], fill=col)
for i, c0 in enumerate("NESW"): a = math.tau * i / 4; d.text((512 + math.sin(a) * 392, 512 - math.cos(a) * 392), c0, font=F("Cinzel.ttf", 96), fill=(120, 26, 18) if c0 == "N" else (36, 28, 22), anchor="mm")
save(k, "compass.jpg")
b = Image.new("RGB", (512, 256), (132, 94, 58)); b = metal(512, 256, (140, 100, 62), 11); b = cut(b, (256, 100), "DANNY", F("hand", 84), 3); b = cut(b, (256, 180), "aged 6", F("hand", 54), 3); save(b, "horse.jpg")

# Tarnished brass for cases and fittings: warm, browned toward the edges, finely scratched.
def sheet_metal(rgb, seed):      # no dark rim: it wraps round turned parts
    r = np.random.default_rng(seed); n = lambda k: np.asarray(Image.fromarray((r.random((k, k)) * 255).astype("uint8")).resize((512, 512), Image.BICUBIC)) / 255 - .5
    a = 1 + n(6) * .22 + n(24) * .10 + n(160) * .05; im = Image.fromarray(np.clip(np.array(rgb)[None, None] * a[..., None], 0, 255).astype("uint8")); d = ImageDraw.Draw(im, "RGBA")
    for _ in range(190): x, y = random.randrange(512), random.randrange(512); q = random.uniform(0, 6.3); l = random.randrange(6, 60); d.line((x, y, x + math.cos(q) * l, y + math.sin(q) * l), fill=(255, 250, 230, 34) if random.random() < .5 else (40, 24, 6, 34), width=1)
    return im
save(sheet_metal((214, 170, 92), 21), "brass.jpg"); save(sheet_metal((200, 198, 190), 22), "nickel.jpg")
# A deck for the saloon: 13 x 4 faces and a back, one sheet. Square indices of the time are big and plain.
cw, ch = 200, 280; sheet = Image.new("RGB", (cw * 13, ch * 5), (20, 10, 10)); SU = [("S", (26, 22, 22)), ("H", (150, 26, 22)), ("D", (150, 26, 22)), ("C", (26, 22, 22))]
def pip(s, size, col):
    n = size * 4; l = Image.new("L", (n, n), 0); d = ImageDraw.Draw(l); u = n / 100
    if s == "H": d.ellipse((8 * u, 12 * u, 53 * u, 57 * u), fill=255); d.ellipse((47 * u, 12 * u, 92 * u, 57 * u), fill=255); d.polygon([(11 * u, 46 * u), (89 * u, 46 * u), (50 * u, 94 * u)], fill=255)
    if s == "D": d.polygon([(50 * u, 4 * u), (86 * u, 50 * u), (50 * u, 96 * u), (14 * u, 50 * u)], fill=255)
    if s == "S": d.ellipse((8 * u, 38 * u, 52 * u, 80 * u), fill=255); d.ellipse((48 * u, 38 * u, 92 * u, 80 * u), fill=255); d.polygon([(10 * u, 54 * u), (90 * u, 54 * u), (50 * u, 4 * u)], fill=255); d.polygon([(50 * u, 56 * u), (66 * u, 97 * u), (34 * u, 97 * u)], fill=255)
    if s == "C":
        for x, y in ((50, 27), (27, 58), (73, 58)): d.ellipse(((x - 22) * u, (y - 22) * u, (x + 22) * u, (y + 22) * u), fill=255)
        d.polygon([(50 * u, 40 * u), (66 * u, 97 * u), (34 * u, 97 * u)], fill=255)
    return l.resize((size, size), Image.LANCZOS), col
LAY = {1: [(.5, .5)], 2: [(.5, .2), (.5, .8)], 3: [(.5, .2), (.5, .5), (.5, .8)], 4: [(.3, .2), (.7, .2), (.3, .8), (.7, .8)], 5: [(.3, .2), (.7, .2), (.5, .5), (.3, .8), (.7, .8)], 6: [(x, y) for x in (.3, .7) for y in (.2, .5, .8)]}
LAY[7] = LAY[6] + [(.5, .35)]; LAY[8] = LAY[7] + [(.5, .65)]; LAY[9] = [(x, y) for x in (.3, .7) for y in (.18, .39, .61, .82)] + [(.5, .5)]; LAY[10] = LAY[9][:8] + [(.5, .285), (.5, .715)]
from itertools import product
for si, (s, col) in enumerate(SU):
    for r in range(13):
        f = paper(cw, ch, (226, 214, 188), .07, si * 20 + r); d = ImageDraw.Draw(f); t = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][r]
        def corner():
            q = Image.new("RGBA", (50, 84), (0, 0, 0, 0)); ImageDraw.Draw(q).text((25, 24), t, font=F("Rye-Regular.ttf", 36 if t != "10" else 29), fill=col, anchor="mm"); m, c0 = pip(s, 28, col); q.paste(c0 + (255,), (11, 48), m); return q
        q = corner(); f.paste(q, (4, 6), q); q = q.rotate(180); f.paste(q, (cw - 54, ch - 90), q)
        if r < 10:
            for x, y in LAY[r + 1]:
                z = 96 if r == 0 else 40; m, c0 = pip(s, z, col); m = m.rotate(180) if y > .5 and r else m; f.paste(c0, (int(x * cw - z / 2), int(y * ch - z / 2)), m)
        else:       # court cards: a double-ended bust cut from the plates, in two inks
            src = [LAD, WOMAN, MAN][r - 10]; box = [(300, 200, 680, 560), (130, 130, 860, 940), (270, 260, 710, 700)][r - 10]
            g = Image.open(src).convert("L").crop(box); g = ImageOps.autocontrast(ImageOps.fit(g, (112, 100), Image.LANCZOS), cutoff=3); g = ImageOps.colorize(ImageOps.posterize(g, 2), (34, 24, 26), (226, 206, 160), [(128, 40, 30), (150, 110, 40), (40, 56, 96)][r - 10])
            f.paste(g, (44, 38)); f.paste(g.rotate(180), (44, ch - 138)); d.rectangle((42, 36, 157, ch - 37), outline=col, width=2); d.line((42, ch / 2, 157, ch / 2), fill=col, width=2); m, c0 = pip(s, 26, col); f.paste(c0, (50, 42), m); f.paste(c0, (cw - 76, ch - 68), m.rotate(180))
        d.rectangle((0, 0, cw - 1, ch - 1), outline=(150, 132, 100), width=2); sheet.paste(f, (r * cw, si * ch))
k = paper(cw, ch, (128, 34, 28), .10, 77); d = ImageDraw.Draw(k); d.rectangle((0, 0, cw - 1, ch - 1), outline=(214, 196, 160), width=9)
for y, x in product(range(-2, 30), range(-2, 22)): X, Y = 10 + x * 10, 10 + y * 10; (15 < X < cw - 15 and 15 < Y < ch - 15) and d.ellipse((X - 2.4, Y - 2.4, X + 2.4, Y + 2.4) if (x + y) % 2 else (X - 1, Y - 1, X + 1, Y + 1), fill=(214, 184, 140))
m, _ = pip("C", 70, 0); d.ellipse((50, 90, 150, 190), fill=(112, 26, 22), outline=(214, 184, 140), width=3); k.paste((214, 184, 140), (65, 104), m)
for i in range(13): sheet.paste(k, (i * cw, 4 * ch))
save(sheet, "cards.jpg"); print("plates done")
