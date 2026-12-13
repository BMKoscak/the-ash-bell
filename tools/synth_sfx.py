"""Synthesize the hero revolver's mechanical sounds (original, no samples).

Run:  python tools/synth_sfx.py   -> writes audio/sfx/colt_*.wav (44.1 kHz mono 16-bit)

Each click is a short noise transient shaped by a few damped resonances, the way small steel
parts ring. Brass casings get longer, brighter partials and several decaying bounces.
"""
import os
import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "audio", "sfx")
rng = np.random.default_rng(1891)


def t_axis(sec):
    return np.arange(int(SR * sec)) / SR


def band(x, lo, hi, order=4):
    sos = butter(order, [lo, hi], btype="band", fs=SR, output="sos")
    return sosfilt(sos, x)


def hp(x, f, order=2):
    return sosfilt(butter(order, f, btype="high", fs=SR, output="sos"), x)


def lp(x, f, order=2):
    return sosfilt(butter(order, f, btype="low", fs=SR, output="sos"), x)


def click(sec=0.09, partials=((3200, 0.012), (5400, 0.008), (8100, 0.005)), noise_decay=0.0025,
          noise_band=(1800, 12000), level=1.0, body=None):
    """One steel-on-steel contact: a noise snap plus ringing partials."""
    t = t_axis(sec)
    n = band(rng.standard_normal(len(t)), *noise_band) * np.exp(-t / noise_decay)
    ring = np.zeros_like(t)
    for f, d in partials:
        f = f * rng.uniform(0.97, 1.03)
        ring += np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / d)
    y = n * 1.2 + ring * 0.35
    if body:
        f, d = body  # low thump of the frame or the hand
        y += np.sin(2 * np.pi * f * t) * np.exp(-t / d) * 0.6
    return y * level


def place(dst, src, at, gain=1.0):
    i = int(at * SR)
    end = min(len(dst), i + len(src))
    dst[i:end] += src[: end - i] * gain


def finish(y, name, peak=0.89, fade=0.004):
    y = hp(y, 60)
    y = y / (np.max(np.abs(y)) + 1e-9) * peak
    nf = int(fade * SR)
    if nf:
        y[-nf:] *= np.linspace(1, 0, nf)
    data = (np.clip(y, -1, 1) * 32767).astype(np.int16)
    import wave
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data.tobytes())
    print("wrote", name, round(len(y) / SR, 2), "s")


def hammer_cock():
    # Thumb drags the hammer back: a soft friction slide, the bolt click, then the sear "clack".
    y = np.zeros(int(SR * 0.32))
    slide = band(rng.standard_normal(int(SR * 0.11)), 900, 5000) * np.hanning(int(SR * 0.11)) * 0.12
    place(y, slide, 0.0)
    place(y, click(partials=((4200, 0.006), (6900, 0.004)), level=0.55), 0.045)
    place(y, click(partials=((2600, 0.018), (4700, 0.011), (7600, 0.006)), body=(320, 0.012), level=1.0), 0.115)
    place(y, click(sec=0.05, partials=((5200, 0.004),), level=0.25), 0.122)
    finish(y, "colt_hammer_cock")


def half_cock():
    y = np.zeros(int(SR * 0.18))
    place(y, click(partials=((3900, 0.007), (6100, 0.005)), level=0.8, body=(280, 0.008)), 0.02)
    finish(y, "colt_half_cock", peak=0.7)


def cylinder_click():
    y = np.zeros(int(SR * 0.12))
    place(y, click(sec=0.1, partials=((4800, 0.005), (7300, 0.003), (9800, 0.002)), noise_decay=0.0015, level=1.0), 0.005)
    finish(y, "colt_cylinder_click", peak=0.55)


def gate(open_):
    y = np.zeros(int(SR * 0.2))
    place(y, band(rng.standard_normal(int(SR * 0.04)), 1500, 7000) * np.hanning(int(SR * 0.04)) * 0.2, 0.0)
    place(y, click(partials=((3600, 0.009), (5800, 0.006)) if open_ else ((3000, 0.011), (5100, 0.007)),
                   body=(420, 0.01), level=0.9), 0.03)
    finish(y, "colt_gate_open" if open_ else "colt_gate_close", peak=0.7)


def ejector():
    # Rod rasps back through the housing and the case pops loose.
    y = np.zeros(int(SR * 0.3))
    n = int(SR * 0.09)
    rasp = band(rng.standard_normal(n), 2000, 9000) * np.hanning(n) * 0.3
    rasp *= 1 + 0.6 * np.sin(2 * np.pi * 90 * np.arange(n) / SR)
    place(y, rasp, 0.0)
    place(y, click(partials=((2900, 0.02), (6400, 0.012), (9100, 0.008)), level=0.7), 0.085)  # brass lets go
    place(y, click(sec=0.05, partials=((3500, 0.005),), level=0.35, body=(500, 0.006)), 0.16)  # rod springs home
    finish(y, "colt_ejector", peak=0.7)


def insert_round():
    y = np.zeros(int(SR * 0.22))
    n = int(SR * 0.06)
    place(y, band(rng.standard_normal(n), 1200, 6000) * np.hanning(n) * 0.25, 0.0)  # case slides into chamber
    place(y, click(partials=((2300, 0.02), (5000, 0.012), (7700, 0.007)), body=(260, 0.012), level=0.75), 0.055)
    finish(y, "colt_round_insert", peak=0.65)


def dry_fire():
    y = np.zeros(int(SR * 0.2))
    place(y, click(partials=((2100, 0.02), (4300, 0.012), (6600, 0.007)), body=(240, 0.018), level=1.0), 0.01)
    finish(y, "colt_dry_fire", peak=0.8)


def brass(k):
    # A spent .45 case hitting ground: bright partials, 3-5 bounces, each softer and closer together.
    y = np.zeros(int(SR * 0.9))
    at = 0.0
    gap = rng.uniform(0.11, 0.16)
    g = 1.0
    base = rng.uniform(4300, 5200)
    for i in range(rng.integers(3, 6)):
        parts = ((base, 0.09), (base * 2.71, 0.05), (base * 4.13, 0.03), (base * 0.61, 0.06))
        place(y, click(sec=0.35, partials=parts, noise_decay=0.0012, noise_band=(3000, 14000), level=g), at)
        at += gap
        gap *= rng.uniform(0.55, 0.7)
        g *= rng.uniform(0.45, 0.6)
    finish(y, f"colt_brass_{k}", peak=0.6, fade=0.05)


def spin():
    # Free-spinning cylinder on inspect: a run of ratchet clicks that slows down.
    y = np.zeros(int(SR * 1.3))
    at, gap, g = 0.0, 0.028, 0.9
    while at < 1.15:
        place(y, click(sec=0.06, partials=((5200, 0.003), (8300, 0.002)), noise_decay=0.001, level=g), at)
        at += gap
        gap *= 1.07
        g *= 0.965
    finish(y, "colt_spin", peak=0.5, fade=0.05)


def holster_draw():
    # Leather-and-steel draw: a cloth rustle with a faint metal kiss at the end.
    y = np.zeros(int(SR * 0.45))
    n = int(SR * 0.3)
    rustle = lp(band(rng.standard_normal(n), 300, 4000), 3000) * np.hanning(n)
    rustle *= 0.6 + 0.4 * np.abs(np.sin(2 * np.pi * 7 * np.arange(n) / SR))
    place(y, rustle * 0.5, 0.0)
    place(y, click(partials=((3400, 0.02), (6100, 0.012)), level=0.35), 0.27)
    finish(y, "colt_draw", peak=0.55, fade=0.03)


def shot_tail():
    # Long rolling echo layered under the existing shot: low filtered noise, slow decay, two slaps.
    sec = 2.4
    t = t_axis(sec)
    n = lp(rng.standard_normal(len(t)), 900, order=3) * np.exp(-t / 0.55)
    n += lp(rng.standard_normal(len(t)), 300, order=2) * np.exp(-t / 0.9) * 0.6
    y = n * np.clip(t / 0.02, 0, 1)
    for d, g in ((0.19, 0.35), (0.42, 0.2), (0.78, 0.12)):
        slap = lp(rng.standard_normal(int(SR * 0.25)), 1400) * np.exp(-t_axis(0.25) / 0.05)
        place(y, slap, d, g * 3)
    finish(y, "colt_shot_tail", peak=0.7, fade=0.2)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    hammer_cock(); half_cock(); cylinder_click(); gate(True); gate(False); ejector()
    insert_round(); dry_fire(); spin(); holster_draw(); shot_tail()
    for k in range(3):
        brass(k)
