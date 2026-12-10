"""Mechanical UI sounds: modal synthesis (struck resonances) of switches and latches."""
import numpy as np
from scipy import signal
from scipy.io import wavfile
import subprocess, os

SR = 44100
OUT = "/tmp/audio_reference_out"
os.makedirs(OUT, exist_ok=True)


def save(name, x, peak):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    fade = int(0.004 * SR)
    x[-fade:] *= np.linspace(1, 0, fade)
    wav = os.path.join(OUT, name + ".wav")
    wavfile.write(wav, SR, (x * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav,
                    "-c:a", "libvorbis", "-q:a", "7", wav[:-4] + ".ogg"], check=True)


def resonator(x, f, decay):
    """Two-pole resonance at f Hz whose ring dies at exp(-decay * t)."""
    r = np.exp(-decay / SR)
    a = [1, -2 * r * np.cos(2 * np.pi * f / SR), r * r]
    return signal.lfilter([1 - r], a, x)


def strike(n, rng, sharp=1.0):
    """Short excitation: an impulse plus ~1 ms of decaying noise."""
    e = np.zeros(n)
    k = int(0.0015 * SR)
    e[:k] = rng.standard_normal(k) * np.exp(-np.arange(k) / (k / (4 * sharp)))
    e[0] += 3.0
    return e


def hit(dur, modes, rng, sharp=1.0, jitter=0.04):
    """Excite a set of (freq, decay, amp) modes; jitter detunes each take slightly."""
    n = int(dur * SR)
    e = strike(n, rng, sharp)
    out = np.zeros(n)
    for f, d, a in modes:
        f *= 1 + rng.uniform(-jitter, jitter)
        out += a * resonator(e, f, d)
    return out


def place(buf, x, at):
    i = int(at * SR)
    buf[i:i + len(x)] += x[: len(buf) - i]


# Hover: a faint, dry plastic tick. Meant to sit far under everything else.
def hover(rng):
    return hit(0.03, [(4300, 900, 1.0), (6900, 1300, 0.6), (2700, 700, 0.35)], rng, sharp=2)


# Button: a stiff push-switch. Press (click + housing thud), then a lighter release.
def button(rng):
    buf = np.zeros(int(0.14 * SR))
    press = hit(0.08, [(3100, 380, 1.0), (5300, 520, 0.7), (7600, 800, 0.4),
                       (430, 90, 0.9), (980, 140, 0.5)], rng, sharp=1.5)
    release = hit(0.05, [(3600, 500, 0.6), (6100, 700, 0.4), (520, 120, 0.3)], rng, sharp=2)
    place(buf, press, 0.0)
    place(buf, release * 0.45, rng.uniform(0.048, 0.062))
    return buf


# Select: a heavier latch, like a breaker or relay engaging, with a short spring ring.
def select(rng):
    buf = np.zeros(int(0.32 * SR))
    thunk = hit(0.15, [(170, 40, 1.4), (340, 70, 0.8), (2400, 300, 0.5),
                       (4800, 500, 0.4)], rng, sharp=0.8)
    latch = hit(0.10, [(2900, 260, 1.0), (4400, 380, 0.8), (6800, 600, 0.5),
                       (700, 110, 0.5)], rng, sharp=1.6)
    spring = hit(0.30, [(2260, 14, 0.06), (3410, 20, 0.04)], rng, jitter=0.01)
    place(buf, thunk, 0.0)
    place(buf, latch, rng.uniform(0.022, 0.03))
    place(buf, spring, 0.025)
    return buf


for i in range(3):
    rng = np.random.default_rng(100 + i)
    save(f"ui_hover_{i+1}", hover(rng), 0.30)
    save(f"ui_button_{i+1}", button(rng), 0.80)
    save(f"ui_select_{i+1}", select(rng), 0.85)
