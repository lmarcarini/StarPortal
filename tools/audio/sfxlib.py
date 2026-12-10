"""Shared synthesis helpers for the sound scripts under tools/audio/.

Factored from tools/audio/reference/ (ui_mech.py, synth.py, voices.py). A group script does:

    import sys, os
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import sfxlib as S
    rng = S.rng_for("ui_click", take)          # seeded: re-running regenerates the same file
    S.save_ogg("ui", "ui_click", take, samples, peak=0.8)

Output: audio/sfx/<group>/<id>_<take>.ogg relative to the repo root, mono, 44.1 kHz,
Ogg Vorbis q5 via ffmpeg, peak-normalised, 4 ms fade-out to avoid a click at the end.
Needs numpy, scipy and ffmpeg (libvorbis).
"""
import os
import subprocess
import tempfile
import zlib

import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
BLOCK = 64  # formant_cascade coefficient update interval, samples
REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


# ---------------------------------------------------------------- output
def rng_for(sound_id, take=1):
    """A numpy Generator seeded from the id and take number (stable across runs)."""
    return np.random.default_rng(zlib.crc32(f"{sound_id}:{take}".encode()))


def normalise(x, peak=0.85, fade_s=0.004):
    """Scale to the given peak (0..1) and fade the last fade_s seconds to zero."""
    x = np.nan_to_num(np.asarray(x, dtype=np.float64))
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    fade = min(int(fade_s * SR), len(x))
    if fade > 0:
        x[-fade:] *= np.linspace(1, 0, fade)
    return x


def out_path(group, sound_id, take):
    """Absolute path of audio/sfx/<group>/<id>_<take>.ogg."""
    return os.path.join(REPO_ROOT, "audio", "sfx", group, f"{sound_id}_{take}.ogg")


def save_ogg(group, sound_id, take, samples, peak=0.85, quality=5):
    """Normalise and write audio/sfx/<group>/<id>_<take>.ogg; returns the path."""
    x = normalise(samples, peak)
    path = out_path(group, sound_id, take)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "x.wav")
        wavfile.write(wav, SR, (x * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-ac", "1",
                        "-c:a", "libvorbis", "-q:a", str(quality), path], check=True)
    return path


def report(x):
    """(peak, rms, seconds) of samples, for numeric checks."""
    x = np.asarray(x)
    return float(np.max(np.abs(x))), float(np.sqrt(np.mean(x * x))), len(x) / SR


# ---------------------------------------------------------------- basics
def t(dur):
    """Time axis of dur seconds."""
    return np.arange(int(SR * dur)) / SR


def env(n, attack, release, curve=4.0):
    """Linear attack, exponential release envelope of n samples."""
    e = np.ones(n)
    na, nr = int(attack * SR), int(release * SR)
    if na:
        e[:na] = np.linspace(0, 1, na)
    if nr:
        e[-nr:] *= np.exp(-curve * np.linspace(0, 1, nr))
    return e


def place(buf, x, at):
    """Add x into buf starting at at seconds (clipped to the buffer)."""
    i = int(at * SR)
    if i >= len(buf):
        return
    buf[i:i + len(x)] += x[: len(buf) - i]


def bp(x, lo, hi, order=2):
    """Band-pass filter."""
    return signal.sosfilt(signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos"), x)


def lp(x, f, order=2):
    """Low-pass filter."""
    return signal.sosfilt(signal.butter(order, f, fs=SR, output="sos"), x)


def smooth(x, hz):
    """Zero-phase one-pole smoothing (for control curves)."""
    return signal.sosfiltfilt(signal.butter(1, hz, fs=SR, output="sos"), x)


def band_noise(n, centre, width, rng):
    """n samples of Gaussian noise band-passed around centre Hz."""
    lo, hi = max(100, centre - width / 2), min(SR / 2 - 500, centre + width / 2)
    return signal.sosfilt(signal.butter(2, [lo, hi], btype="band", fs=SR, output="sos"),
                          rng.standard_normal(n))


# ---------------------------------------------------------------- modal (struck) sounds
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
    """Excite (freq, decay, amp) modes with a strike; jitter detunes each take slightly."""
    n = int(dur * SR)
    e = strike(n, rng, sharp)
    out = np.zeros(n)
    for f, d, a in modes:
        f *= 1 + rng.uniform(-jitter, jitter)
        out += a * resonator(e, f, d)
    return out


# ---------------------------------------------------------------- voices
def glottal(f0):
    """Rosenberg-style glottal flow pulses from a per-sample f0 array.
    Returns (differentiated flow, flow): the first is the source for formant_cascade."""
    ph = np.cumsum(f0 / SR) % 1.0
    tp, tn = 0.42, 0.16
    g = np.where(ph < tp, 0.5 * (1 - np.cos(np.pi * ph / tp)),
                 np.where(ph < tp + tn, np.cos(0.5 * np.pi * (ph - tp) / tn), 0.0))
    return np.diff(g, prepend=0.0) * 40, g


def formant_cascade(x, tracks, bws):
    """Time-varying cascade of resonators. tracks: per-sample frequency arrays (one per
    formant), bws: bandwidth in Hz per formant. Coefficients update every BLOCK samples."""
    y = np.asarray(x, dtype=np.float64).copy()
    for F, bw in zip(tracks, bws):
        zi = np.zeros(2)
        out = np.empty_like(y)
        for i in range(0, len(y), BLOCK):
            r = np.exp(-np.pi * bw / SR)
            a1, a2 = -2 * r * np.cos(2 * np.pi * F[i] / SR), r * r
            out[i:i + BLOCK], zi = signal.lfilter([1 + a1 + a2], [1, a1, a2],
                                                  y[i:i + BLOCK], zi=zi)
        y = out
    return y
