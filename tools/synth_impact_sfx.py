"""Synthesize surface bullet impact SFX and a non-looping fire ignition whoosh.

Run: python tools/synth_impact_sfx.py -> writes audio/sfx/*.wav (44.1 kHz mono 16-bit)
"""
import os
import wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "audio", "sfx")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1893)


def t_axis(sec):
    return np.arange(int(SR * sec)) / SR


def band(x, lo, hi, order=4):
    return sosfilt(butter(order, [lo, hi], btype="band", fs=SR, output="sos"), x)


def lp(x, f, order=2):
    return sosfilt(butter(order, f, btype="low", fs=SR, output="sos"), x)


def hp(x, f, order=2):
    return sosfilt(butter(order, f, btype="high", fs=SR, output="sos"), x)


def finish(y, name, peak=0.82, fade=0.01):
    y = hp(y, 50)
    y = y / (np.max(np.abs(y)) + 1e-9) * peak
    nf = int(fade * SR)
    if nf and nf < len(y):
        y[-nf:] *= np.linspace(1.0, 0.0, nf)
    data = (np.clip(y, -1.0, 1.0) * 32767).astype(np.int16)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print("wrote", path, round(len(y) / SR, 2), "s")


def impact_wood():
    t = t_axis(0.24)
    crack = band(rng.standard_normal(len(t)), 900, 4800) * np.exp(-t / 0.016)
    splinter = band(rng.standard_normal(len(t)), 2200, 7500) * np.exp(-t / 0.045) * 0.45
    thump = (np.sin(2 * np.pi * 175 * t) * 0.7 + np.sin(2 * np.pi * 290 * t) * 0.4) * np.exp(-t / 0.032)
    finish(crack * 1.1 + splinter + thump, "impact_wood", peak=0.80)


def impact_stone():
    t = t_axis(0.28)
    snap = band(rng.standard_normal(len(t)), 1800, 9000) * np.exp(-t / 0.012)
    grit = band(rng.standard_normal(len(t)), 600, 3200) * np.exp(-t / 0.055) * 0.5
    chip = np.sin(2 * np.pi * 1450 * t) * np.exp(-t / 0.018) * 0.25 + np.sin(2 * np.pi * 2700 * t) * np.exp(-t / 0.010) * 0.18
    # Tiny tumbling pebble tick
    pebble = np.zeros_like(t)
    i = int(0.08 * SR)
    pt = t_axis(0.06)
    pebble[i:i + len(pt)] = band(rng.standard_normal(len(pt)), 2000, 8000) * np.exp(-pt / 0.008) * 0.22
    finish(snap * 1.2 + grit + chip + pebble, "impact_stone", peak=0.82)


def impact_metal():
    t = t_axis(0.55)
    snap = band(rng.standard_normal(len(t)), 2500, 12000) * np.exp(-t / 0.006)
    ring = np.zeros_like(t)
    for f, d, a in [(1860, 0.18, 0.5), (3120, 0.13, 0.42), (4890, 0.09, 0.28), (7240, 0.05, 0.16)]:
        ring += np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / d) * a
    # Subtle ricochet whine
    f0 = rng.uniform(2400, 3400)
    freq = f0 * np.exp(-t * 3.8)
    whine = np.sin(2 * np.pi * np.cumsum(freq) / SR) * np.exp(-t / 0.11) * 0.22
    finish(snap * 1.1 + ring + whine, "impact_metal", peak=0.84)


def impact_dust():
    t = t_axis(0.22)
    thud = lp(rng.standard_normal(len(t)), 520) * np.exp(-t / 0.045) * 1.2
    puff = band(rng.standard_normal(len(t)), 700, 3600) * np.exp(-t / 0.035) * 0.45
    finish(thud + puff, "impact_dust", peak=0.75)


def impact_flesh():
    t = t_axis(0.20)
    thump = np.sin(2 * np.pi * 115 * t) * np.exp(-t / 0.036) * 0.9
    slap = band(rng.standard_normal(len(t)), 500, 2600) * np.exp(-t / 0.022) * 0.85
    finish(thump + slap, "impact_flesh", peak=0.80)


def fire_ignite():
    t = t_axis(0.95)
    env = np.clip(t / 0.08, 0.0, 1.0) * np.exp(-np.maximum(0.0, t - 0.08) / 0.26)
    whoosh_lo = lp(rng.standard_normal(len(t)), 420) * env * 1.3
    whoosh_mid = band(rng.standard_normal(len(t)), 350, 2200) * env * 0.8
    crackle = band(rng.standard_normal(len(t)), 2200, 7500) * (rng.random(len(t)) > 0.996) * env * 2.5
    finish(whoosh_lo + whoosh_mid + crackle, "fire_ignite", peak=0.82, fade=0.06)


impact_wood()
impact_stone()
impact_metal()
impact_dust()
impact_flesh()
fire_ignite()
