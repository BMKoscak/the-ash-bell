"""Cutscene sounds, synthesized: a cast-bronze bell toll and a knock heard through rock.
Run: python tools/synth_cine_sfx.py  -> audio/sfx/bell_toll.wav, audio/sfx/deep_knock.wav"""
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

SR = 44100
rng = np.random.default_rng(7)

def save(name, x):
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.89
    wavfile.write(f"audio/sfx/{name}.wav", SR, (x * 32767).astype(np.int16))

def bell(f0=146.8, dur=7.5):
    t = np.arange(int(SR * dur)) / SR
    # Church-bell partials relative to the nominal: hum, prime, tierce (minor third), quint, nominal, upper partials.
    parts = [(0.5, 0.9, 1.6), (1.0, 1.0, 1.1), (1.183, 0.65, 0.9), (1.506, 0.35, 0.75), (2.0, 0.8, 0.55),
             (2.514, 0.32, 0.45), (2.662, 0.25, 0.4), (3.011, 0.2, 0.3), (4.166, 0.12, 0.22), (5.433, 0.08, 0.16)]
    x = np.zeros_like(t)
    for ratio, amp, decay in parts:
        f = f0 * ratio
        beat = 1.0 + 0.004 * np.sin(2 * np.pi * (0.7 + ratio * 0.13) * t)   # slow beating of the split partials
        env = np.exp(-t / (decay * dur * 0.42))
        x += amp * env * np.sin(2 * np.pi * f * t * beat + rng.uniform(0, 6.28))
    strike = rng.standard_normal(len(t)) * np.exp(-t / 0.012) * 0.6
    sos = butter(2, [800, 6000], btype="band", fs=SR, output="sos")
    x += sosfilt(sos, strike)
    # a little room: two short reflections
    out = x.copy()
    for d, g in [(0.061, 0.35), (0.113, 0.22), (0.197, 0.14)]:
        n = int(d * SR)
        out[n:] += g * x[:-n]
    fade = np.minimum(1.0, (len(t) - np.arange(len(t))) / (SR * 0.4))
    return out * fade

def knock(dur=1.6):
    t = np.arange(int(SR * dur)) / SR
    body = np.sin(2 * np.pi * 62 * t * (1 - 0.15 * t)) * np.exp(-t / 0.16)
    wood = sosfilt(butter(2, [180, 900], btype="band", fs=SR, output="sos"), rng.standard_normal(len(t))) * np.exp(-t / 0.035)
    rumble = sosfilt(butter(2, 120, btype="low", fs=SR, output="sos"), rng.standard_normal(len(t))) * np.exp(-t / 0.5) * 0.6
    x = body * 1.0 + wood * 0.8 + rumble
    # heard through rock: everything above ~1.2 kHz gone
    return sosfilt(butter(3, 1200, btype="low", fs=SR, output="sos"), x)

save("bell_toll", bell())
save("deep_knock", knock())
print("ok")
