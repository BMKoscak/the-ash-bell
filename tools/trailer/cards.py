"""Animated trailer cards for The Ash Bell, rendered as PNG frame sequences.

    python -I tools/trailer/cards.py <out_dir>

Every card is drawn at 1920x1080, 30 fps, already letterboxed to 2.39:1 so it cuts straight
against the graded footage. Text uses Cinzel; motion is tracking that tightens as the words
land, a slow push, a warm bloom and embers drifting up through the frame.
"""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUT = sys.argv[1]
W, H, FPS = 1920, 1080, 30
BAR = 138  # 2.39:1 letterbox
FONT = "assets/fonts/Cinzel.ttf"
BONE = (238, 226, 204)
BRASS = (214, 170, 104)
EMBER = (255, 120, 40)


def font(size, weight=700):
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_axes([weight])
    except Exception:
        pass
    return f


def ease_out(x):
    x = min(max(x, 0.0), 1.0)
    return 1 - (1 - x) ** 3


def text_layer(lines, t):
    """lines: [(text, size, weight, colour, tracking_from, tracking_to, y, delay)]"""
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for text, size, weight, col, tr0, tr1, y, delay in lines:
        k = ease_out((t - delay) / 1.1)
        if k <= 0:
            continue
        f = font(size, weight)
        tr = tr0 + (tr1 - tr0) * k
        widths = [d.textlength(c, font=f) for c in text]
        total = sum(widths) + tr * (len(text) - 1)
        x = W / 2 - total / 2
        a = int(255 * min(1.0, k * 1.4))
        for c, w in zip(text, widths):
            d.text((x, y), c, font=f, fill=col + (a,))
            x += w + tr
    return layer


class Embers:
    def __init__(self, seed, n=70, burst=False):
        r = np.random.default_rng(seed)
        self.n = n
        self.x = r.uniform(0, W, n)
        self.y = r.uniform(H * 0.4, H + 200, n) if not burst else r.normal(H * 0.5, 30, n)
        if burst:
            self.x = r.normal(W / 2, 60, n)
        ang = r.uniform(-np.pi * 0.9, -np.pi * 0.1, n) if burst else np.full(n, -np.pi / 2)
        sp = r.uniform(250, 700, n) if burst else r.uniform(30, 110, n)
        self.vx = np.cos(ang) * sp + (0 if burst else r.uniform(-20, 20, n))
        self.vy = np.sin(ang) * sp
        self.size = r.uniform(1.2, 3.6, n)
        self.life = r.uniform(1.5, 4.5, n)
        self.phase = r.uniform(0, 6.28, n)
        self.burst = burst

    def draw(self, img, t, strength=1.0):
        d = ImageDraw.Draw(img)
        drag = np.exp(-1.6 * t) if self.burst else 1.0
        dist = (1 - drag) / 1.6 if self.burst else t
        xs = self.x + self.vx * dist + 18 * np.sin(t * 1.7 + self.phase)
        ys = self.y + self.vy * dist - (60 * t * t if self.burst else 0)
        for i in range(self.n):
            fade = max(0.0, 1 - t / self.life[i]) if self.burst else 1.0
            fl = 0.6 + 0.4 * np.sin(t * 9 + self.phase[i])
            a = int(255 * fade * fl * strength)
            if a <= 4:
                continue
            s = self.size[i]
            d.ellipse((xs[i] - s, ys[i] - s, xs[i] + s, ys[i] + s), fill=EMBER + (a,))


def finish(img, push):
    """Push-in, bloom, letterbox, grain."""
    if push != 1.0:
        w2, h2 = int(W * push), int(H * push)
        img = img.resize((w2, h2), Image.BICUBIC).crop(((w2 - W) // 2, (h2 - H) // 2, (w2 - W) // 2 + W, (h2 - H) // 2 + H))
    rgb = img.convert("RGB")
    bloom = rgb.filter(ImageFilter.GaussianBlur(14))
    a = np.asarray(rgb, np.float32)
    b = np.asarray(bloom, np.float32)
    out = 255 - (255 - a) * (255 - b * 0.55) / 255  # screen
    out += np.random.default_rng().normal(0, 4.0, out.shape[:2])[:, :, None]
    out[:BAR] = 0
    out[H - BAR:] = 0
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def card(name, seconds, lines, seed=1, embers=True, fade_out=0.35):
    path = os.path.join(OUT, name)
    os.makedirs(path, exist_ok=True)
    em = Embers(seed)
    n = int(seconds * FPS)
    for i in range(n):
        t = i / FPS
        img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
        if embers:
            em.draw(img, t + 2.0, 0.55)
        img.alpha_composite(text_layer(lines, t))
        k = 1.0
        if t > seconds - fade_out:
            k = max(0.0, (seconds - t) / fade_out)
        frame = finish(img, 1.045 - 0.045 * ease_out(t / seconds))
        if k < 1.0:
            frame = Image.fromarray((np.asarray(frame, np.float32) * k).astype(np.uint8))
        frame.save(os.path.join(path, f"{i:04d}.png"))
    print("card", name, n)


def logo_reveal(name, seconds, logo_path, tag_lines):
    """Black, a toll, embers burst, the logo burns in under a light sweep, then the tagline."""
    path = os.path.join(OUT, name)
    os.makedirs(path, exist_ok=True)
    logo = Image.open(logo_path).convert("RGBA")
    lw = 980
    logo = logo.resize((lw, int(logo.height * lw / logo.width)), Image.LANCZOS)
    la = np.asarray(logo, np.float32)
    burst = Embers(9, 160, burst=True)
    drift = Embers(4, 80)
    n = int(seconds * FPS)
    lx = (W - logo.width) // 2
    ly = 185
    for i in range(n):
        t = i / FPS
        img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
        drift.draw(img, t + 3.0, 0.5 * ease_out(t / 1.5))
        if t > 0.35:
            burst.draw(img, t - 0.35, 1.0)
        # Logo burns in from 0.4 s: opacity plus a bright diagonal sweep inside its alpha.
        k = ease_out((t - 0.4) / 1.6)
        if k > 0:
            arr = la.copy()
            yy, xx = np.mgrid[0:arr.shape[0], 0:arr.shape[1]]
            sweep_pos = (t - 0.5) * 900 - 200
            band = np.exp(-(((xx + yy * 0.6) - sweep_pos) / 70.0) ** 2)
            arr[:, :, :3] = np.clip(arr[:, :, :3] + band[:, :, None] * 160, 0, 255)
            arr[:, :, 3] *= k
            img.alpha_composite(Image.fromarray(arr.astype(np.uint8), "RGBA"), (lx, ly))
        img.alpha_composite(text_layer(tag_lines, t))
        k_out = 1.0
        if t > seconds - 0.6:
            k_out = max(0.0, (seconds - t) / 0.6)
        frame = finish(img, 1.06 - 0.06 * ease_out(t / seconds))
        if k_out < 1.0:
            frame = Image.fromarray((np.asarray(frame, np.float32) * k_out).astype(np.uint8))
        frame.save(os.path.join(path, f"{i:04d}.png"))
    print("logo", name, n)


def ember_overlay(name, seconds):
    """Embers on black, for screen-blending over the drop."""
    path = os.path.join(OUT, name)
    os.makedirs(path, exist_ok=True)
    em = Embers(21, 110)
    for i in range(int(seconds * FPS)):
        t = i / FPS
        img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
        em.draw(img, t, 0.8)
        img.convert("RGB").filter(ImageFilter.GaussianBlur(0.8)).save(os.path.join(path, f"{i:04d}.png"))
    print("embers", name)


if __name__ == "__main__":
    only = sys.argv[2:] or None
    C = H // 2

    def want(n):
        return only is None or n in only

    if want("studio"):
        card("studio", 3.2, [("BLIND DRAGON STUDIOS", 40, 700, BRASS, 40, 18, C - 40, 0.2),
                             ("PRESENTS", 24, 600, BONE, 30, 14, C + 26, 0.7)], seed=2)
    if want("year"):
        card("year", 3.0, [("1891", 64, 800, BONE, 60, 24, C - 70, 0.1),
                           ("RED HOLLOW  ·  ARIZONA TERRITORY", 30, 600, BRASS, 24, 10, C + 20, 0.5)], seed=3)
    if want("six"):
        card("six", 1.3, [("SIX CHAMBERS.", 92, 900, BONE, 50, 14, C - 60, 0.0)], seed=5, fade_out=0.1)
    if want("one"):
        card("one", 1.3, [("ONE BELL.", 92, 900, BONE, 50, 14, C - 60, 0.0)], seed=6, fade_out=0.1)
    if want("graves"):
        card("graves", 1.7, [("EVERY GRAVE", 92, 900, BONE, 40, 12, C - 120, 0.0),
                             ("IS LISTENING.", 92, 900, (240, 150, 80), 40, 12, C + 0, 0.25)], seed=7, fade_out=0.12)
    if want("logo"):
        logo_reveal("logo", 6.5, "assets/brand/the_ash_bell_logo.png",
                    [("VERSION 1.9  ·  THE CHOIR", 30, 700, BRASS, 30, 12, 815, 2.6)])
    if want("end"):
        card("end", 4.5, [("OUT NOW", 70, 900, BONE, 40, 16, C - 110, 0.2),
                          ("FIVE CHAPTERS  ·  FREE ON ITCH.IO", 40, 700, BRASS, 30, 14, C - 10, 0.6),
                          ("blind-dragon-studios.itch.io/the-ash-bell", 26, 500, (190, 180, 165), 6, 3, C + 60, 1.0)],
             seed=8, fade_out=1.0)
    if want("choir"):
        card("choir", 1.7, [("THE LIVING", 92, 900, BONE, 40, 12, C - 120, 0.0),
                            ("SING FOR THEM.", 92, 900, (240, 150, 80), 40, 12, C + 0, 0.25)], seed=10, fade_out=0.12)
    if want("dead"):
        card("dead", 1.3, [("THE DEAD WALK.", 92, 900, BONE, 50, 14, C - 60, 0.0)], seed=9, fade_out=0.1)
    if want("embers"):
        ember_overlay("embers", 8.0)
