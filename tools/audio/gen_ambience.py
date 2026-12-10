"""Ambience beds (M17-07): audio/sfx/ambience/<id>_1.ogg, mono, Ogg q5.

Run: python3 tools/audio/gen_ambience.py   (seeded; re-running gives the same files)

Every bed is built to be periodic over its length, so the loop point is seamless by
construction (no crossfade, no click): tones sit on frequencies that complete a whole number of
cycles in the loop, slow modulations complete a whole number of cycles, and noise is made in
the frequency domain (random phases, inverse FFT), which is periodic. Beds are quiet on purpose
(low peak, plus a negative volume_db in bank_ambience.gd). Late-90s military bunker: no music,
no melody, nothing that draws the ear.

  amb_gate_hall   28 s  big concrete hall: wide low ventilation, the Ring's low drone (55 Hz and
                        a slightly detuned partner that beats slowly), faint air hiss in the vault.
  amb_base        24 s  ventilation duct with two soft resonances, a 60 Hz mains hum with
                        harmonics, a faint 6 Hz fan flutter.
  amb_base_deep   30 s  a LOW LAYER mixed over amb_base the deeper the base goes: sub drone
                        (41 Hz and partials, slow beating), rumble below 120 Hz, slow breathing.
  amb_office      20 s  room tone: fluorescent buzz (120 Hz and harmonics), distant ventilation,
                        very faint hiss.
"""
import os
import subprocess
import sys
import tempfile

import numpy as np
from scipy.io import wavfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfxlib as S

SR = S.SR


def noise(n, rng, gain):
    """Periodic noise of n samples, spectrum shaped by gain(freqs_hz); unit RMS."""
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    mag = gain(freqs)
    spec = mag * np.exp(1j * rng.uniform(0, 2 * np.pi, len(freqs)))
    spec[0] = 0
    x = np.fft.irfft(spec, n)
    return x / (np.sqrt(np.mean(x ** 2)) + 1e-12)


def lowpass(fc, order=2):
    return lambda f: 1.0 / np.sqrt(1.0 + (f / fc) ** (2 * order))


def highpass(fc, order=2):
    return lambda f: (f / fc) ** order / np.sqrt(1.0 + (f / fc) ** (2 * order))


def band(lo, hi, order=2):
    lp, hp = lowpass(hi, order), highpass(lo, order)
    return lambda f: lp(f) * hp(f)


def peak(fc, width, height):
    """Gain bump: 1 plus a gaussian of the given height around fc."""
    return lambda f: 1.0 + height * np.exp(-0.5 * ((f - fc) / width) ** 2)


def tone(t, length_s, freq, amp, phase=0.0):
    """Sine at freq snapped to a whole number of cycles per loop."""
    freq = round(freq * length_s) / length_s
    return amp * np.sin(2 * np.pi * freq * t + phase)


def lfo(t, length_s, cycles, depth, phase=0.0):
    """1 +/- depth swinging a whole number of cycles per loop."""
    return 1.0 + depth * np.sin(2 * np.pi * cycles * t / length_s + phase)


def save_loop(sound_id, x, peak_level):
    """Peak-normalise (no end fade: it must loop) and write take 1 as Ogg q5 mono."""
    x = np.nan_to_num(x)
    x = x / (np.max(np.abs(x)) + 1e-9) * peak_level
    path = S.out_path("ambience", sound_id, 1)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "x.wav")
        wavfile.write(wav, SR, (x * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-ac", "1",
                        "-c:a", "libvorbis", "-q:a", "5", path], check=True)
    return path


def gate_hall():
    length = 28
    n, rng = length * SR, S.rng_for("amb_gate_hall")
    t = np.arange(n) / SR
    vent = noise(n, rng, lowpass(500, 2)) * 0.55 * lfo(t, length, 2, 0.15, 1.0)
    air = noise(n, rng, band(1500, 5000)) * 0.02
    ring = (tone(t, length, 55, 1.0) + tone(t, length, 55.5, 0.8)
            + tone(t, length, 110, 0.35, 0.7) + tone(t, length, 165, 0.12, 2.0))
    ring *= lfo(t, length, 1, 0.25, 0.4) * 0.22
    return vent + air + ring


def base():
    length = 24
    n, rng = length * SR, S.rng_for("amb_base")
    t = np.arange(n) / SR
    duct = noise(n, rng, lambda f: band(120, 1400)(f) * peak(340, 60, 1.2)(f) * peak(520, 90, 0.8)(f))
    duct *= 0.5 * lfo(t, length, 1, 0.12)
    flutter = noise(n, rng, band(1200, 3500)) * 0.06 * lfo(t, length, 144, 0.5)
    hum = tone(t, length, 60, 0.06) + tone(t, length, 120, 0.04, 1.1) + tone(t, length, 180, 0.015, 2.3)
    return duct + flutter + hum


def base_deep():
    length = 30
    n, rng = length * SR, S.rng_for("amb_base_deep")
    t = np.arange(n) / SR
    rumble = noise(n, rng, lowpass(120, 3)) * 0.8
    drone = (tone(t, length, 41, 1.0) + tone(t, length, 41.2, 0.8) + tone(t, length, 82, 0.3, 1.3)
             + tone(t, length, 123, 0.08, 0.5))
    breath = lfo(t, length, 3, 0.3, 0.9)
    return (rumble * 0.6 + drone * 0.35) * breath


def office():
    length = 20
    n, rng = length * SR, S.rng_for("amb_office")
    t = np.arange(n) / SR
    room = noise(n, rng, lowpass(350, 2)) * 0.35
    vent = noise(n, rng, band(200, 900)) * 0.12 * lfo(t, length, 1, 0.2)
    hiss = noise(n, rng, band(2000, 6000)) * 0.012
    buzz = (tone(t, length, 120, 0.035) + tone(t, length, 240, 0.02, 0.8)
            + tone(t, length, 360, 0.012, 1.7) + tone(t, length, 480, 0.006, 2.5))
    buzz *= lfo(t, length, 2, 0.1)
    return room + vent + hiss + buzz


BEDS = {"amb_gate_hall": (gate_hall, 0.5), "amb_base": (base, 0.5),
        "amb_base_deep": (base_deep, 0.6), "amb_office": (office, 0.35)}

if __name__ == "__main__":
    for name, (fn, level) in BEDS.items():
        out = save_loop(name, fn(), level)
        print(name, os.path.getsize(out), "bytes")
