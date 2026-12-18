"""Procedural one-shots for the frontier systems: a two-note cowboy whistle, a paper
rustle for survey pages and grave markers, a cinder-silver clink, and a low discovery
toll. Writes 44.1 kHz mono WAVs to audio/sfx/. Run: python -I tools/audio/synth_frontier_sfx.py <repo>"""
import sys, wave, numpy as np
SR = 44100
rng = np.random.default_rng(1891)
out = sys.argv[1] + "/audio/sfx/"

def save(name, x):
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.89
    with wave.open(out + name, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    print("wrote", name, round(len(x) / SR, 2), "s")

def env(n, a, r):
    e = np.ones(n)
    ai = int(a * SR); ri = int(r * SR)
    e[:ai] = np.linspace(0, 1, ai) ** 2
    e[-ri:] *= np.linspace(1, 0, ri) ** 1.5
    return e

def lowpass(x, cut):
    a = np.exp(-2 * np.pi * cut / SR); y = np.zeros_like(x); s = 0.0
    for i in range(len(x)):
        s = (1 - a) * x[i] + a * s; y[i] = s
    return y

# Whistle: rising "wheet", a breath, then a falling "whoo" - with breath noise and vibrato.
def note(f0, f1, dur, vib=5.5):
    t = np.arange(int(dur * SR)) / SR
    f = f0 + (f1 - f0) * (t / dur) ** 0.7 + np.sin(2 * np.pi * vib * t) * 9
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(ph) + 0.08 * np.sin(2 * ph)
    breath = lowpass(rng.standard_normal(len(t)), 3000) * 0.18
    return (tone + breath) * env(len(t), 0.03, 0.12)
gap = np.zeros(int(0.09 * SR))
w = np.concatenate([note(1650, 2450, 0.32), gap, note(2400, 1500, 0.55, 4.5)])
w = np.concatenate([w, np.zeros(int(0.4 * SR))])
w += np.convolve(w, np.exp(-np.arange(int(0.35 * SR)) / (0.08 * SR)) * 0.004, mode="full")[:len(w)]
save("whistle.wav", w)

# Paper: a few crinkle bursts of band-limited noise.
n = int(0.75 * SR); p = np.zeros(n)
for k in range(9):
    st = int(rng.uniform(0, 0.55) * SR); ln = int(rng.uniform(0.02, 0.09) * SR)
    burst = rng.standard_normal(ln) * env(ln, 0.003, ln / SR * 0.8)
    p[st:st + ln] += burst * rng.uniform(0.4, 1.0)
p = p - lowpass(p, 900)          # high-pass: crisp, not thumpy
p = lowpass(p, 7500)
save("paper_pickup.wav", p)

# Silver: inharmonic struck-metal partials, short.
t = np.arange(int(1.1 * SR)) / SR
c = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, a, d in
        [(2210, 1.0, 7), (3480, 0.6, 9), (5170, 0.35, 12), (6890, 0.2, 16), (1310, 0.3, 5)])
c[:int(0.004 * SR)] += rng.standard_normal(int(0.004 * SR)) * 0.6
save("silver_pickup.wav", c * np.minimum(1, t * 400))

# Discovery: a distant low bell, slightly flat, with a long tail.
t = np.arange(int(4.5 * SR)) / SR
b = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, a, d in
        [(98, 1.0, 0.8), (196.6, 0.7, 1.1), (233, 0.45, 1.4), (293, 0.3, 1.8), (392.5, 0.25, 2.2), (523, 0.12, 3.0)])
b = b * np.minimum(1, t * 60)
save("discovery_toll.wav", lowpass(b, 2500))
