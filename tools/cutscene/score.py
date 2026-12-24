"""The opening video's soundtrack: mine sounds, a low score and today's hall, all synthesised.

    python3 tools/cutscene/score.py out.wav

Cue times follow the cut in tools/cutscene/film.py (seconds). Stereo, 44.1 kHz. Needs numpy and
scipy; the helpers come from tools/audio/sfxlib.py.
"""
import os
import sys

import numpy as np
from scipy import ndimage, signal
from scipy.io import wavfile

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio"))
import sfxlib as S  # noqa: E402

SR = S.SR
LENGTH = 49.0
# where each shot starts
FIND, DIG, MARKS, REVEAL, HALL, TITLE = 5.5, 11.5, 22.5, 27.5, 37.5, 44.4
# lamps failing, the last lamp, and today's lights coming on
LAMPS = [REVEAL + t for t in (5.4, 5.9, 6.3, 7.0, 7.6)]
LAST = REVEAL + 9.1
BREAKERS = [HALL + t for t in (0.4, 1.2, 2.0)]

rng = S.rng_for("opening")
N = int(LENGTH * SR)
T = np.arange(N) / SR


def bus():
    return np.zeros((2, N))


def put(b, x, at, gain=1.0, pan=0.0):
    """Adds mono x to stereo bus b; pan -1 (left) to 1 (right)."""
    for ch, g in enumerate((np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4))):
        S.place(b[ch], x * gain * g * 1.2, at)


def curve(*points):
    """A gain over the whole track through (time, level) points."""
    t, v = zip(*points)
    return np.interp(T, t, v)


def reverb(b, seconds, tone, wet, pre=0.02):
    n = int(seconds * SR)
    out = bus()
    for ch in range(2):
        ir = rng.standard_normal(n) * np.exp(-6.0 * np.arange(n) / n)
        ir = S.lp(ir, tone)
        ir /= np.sqrt(np.sum(ir * ir))
        w = signal.fftconvolve(b[ch], ir)[:N]
        d = int(pre * SR)
        out[ch, d:] = w[: N - d]
    return b + wet * out


def norm(x):
    return x / (np.max(np.abs(x)) + 1e-9)


# ---------------------------------------------------------------- effects
def pick(weight=1.0):
    """Steel into salt: a short ring, a dull knock and crumbs."""
    ring = S.hit(0.5, [(2350, 26, 0.5), (3710, 34, 0.35), (5240, 48, 0.2)], rng)
    knock = S.hit(0.5, [(140, 26, 1.0), (260, 34, 0.7), (520, 50, 0.4)], rng)
    n = len(ring)
    crumbs = S.bp(rng.standard_normal(n), 1400, 7000) * np.exp(-np.arange(n) / SR * 22)
    return weight * (0.42 * norm(ring) + 0.9 * norm(knock) + 0.30 * norm(crumbs))


def rubble(dur, grains, low=90):
    """Blocks and crumbs of salt coming down."""
    x = np.zeros(int(dur * SR))
    for _ in range(grains):
        at = dur * 0.85 * rng.beta(1.2, 2.6)
        f = low * 2 ** rng.uniform(0, 4.2)
        g = S.hit(0.25, [(f, 30, 1.0), (f * 1.7, 45, 0.6), (f * 2.9, 70, 0.3)], rng)
        S.place(x, norm(g) * rng.uniform(0.1, 1.0) * (low / f) ** 0.35, at)
    n = len(x)
    wash = S.bp(rng.standard_normal(n), 300, 5000) * np.exp(-np.arange(n) / SR * 2.6)
    return norm(x) + 0.35 * norm(wash)


def ring_voice(dur, base=55.0):
    """The Ring answering a blow: long inharmonic metal, beating slowly."""
    t = S.t(dur)
    x = np.zeros(len(t))
    for r, d, a in ((1, 0.35, 1), (2.01, 0.5, 0.8), (2.76, 0.6, 0.6), (4.07, 0.9, 0.5), (5.41, 1.3, 0.35), (8.9, 2.0, 0.16)):
        for det in (-0.18, 0.21):
            x += a * np.sin(2 * np.pi * (base * r + det * r ** 0.5) * t + rng.uniform(0, 6)) * np.exp(-d * t)
    return norm(x) * np.minimum(t / 0.015, 1)


def lamp_dies():
    """A filament going: two ticks of buzz, a glassy ping."""
    t = S.t(0.6)
    buzz = signal.square(2 * np.pi * 120 * t) * (np.sin(2 * np.pi * 14 * t) > 0) * (t < 0.22)
    ping = S.hit(0.6, [(3100, 18, 0.6), (4870, 26, 0.4), (170, 40, 1.0)], rng)
    return 0.22 * S.bp(buzz, 200, 3500) + 0.8 * norm(ping)


def breaker():
    """A big switch thrown in a concrete hall, and the lamps striking."""
    x = np.zeros(int(1.6 * SR))
    S.place(x, norm(S.hit(1.2, [(62, 9, 1.0), (118, 13, 0.8), (240, 22, 0.5), (910, 40, 0.25)], rng)), 0)
    S.place(x, 0.5 * norm(S.hit(0.4, [(1500, 40, 1), (2600, 60, 0.5)], rng)), 0.045)
    t = S.t(1.2)
    x[: len(t)] += 0.10 * S.bp(signal.sawtooth(2 * np.pi * 120 * t), 200, 2500) * np.exp(-t * 3)
    return x


def boom(dur=5.0):
    t = S.t(dur)
    f = 36 + 40 * np.exp(-t * 9)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 1.0)
    return x + 0.25 * S.lp(rng.standard_normal(len(t)), 180) * np.exp(-t * 5)


# ---------------------------------------------------------------- score
def strings(freq, start, end, attack, release, bright=900.0, voices=5):
    """A section of low strings holding one note (mono)."""
    n = int((end - start + release) * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for _ in range(voices):
        vib = 1 + 0.0025 * np.sin(2 * np.pi * rng.uniform(4.6, 5.6) * t + rng.uniform(0, 6)) * np.minimum(t / 1.5, 1)
        ph = 2 * np.pi * np.cumsum(freq * (1 + rng.normal(0, 0.0022)) * vib) / SR + rng.uniform(0, 6)
        k = int(min(24, 5000 / freq))
        for h in range(1, k + 1):
            x += np.sin(h * ph) / h ** 1.15
    x = S.lp(x, bright, 2)
    bow = 1 + 0.05 * S.smooth(rng.standard_normal(n), 6) * 8
    e = np.minimum(t / attack, 1) ** 1.6
    rel = int(release * SR)
    e[-rel:] *= np.linspace(1, 0, rel) ** 1.5
    return x * e * bow / voices


def note(name):
    names = dict(C=0, Db=1, D=2, Eb=3, E=4, F=5, Gb=6, G=7, Ab=8, A=9, Bb=10, B=11)
    return 440.0 * 2 ** ((names[name[:-1]] - 9) / 12 + int(name[-1]) - 4)


def chord(b, names, start, end, attack, release, gain, bright=900.0):
    for i, nm in enumerate(names):
        for side in (-1, 1):
            put(b, strings(note(nm), start, end, attack, release, bright, 3), start, gain, side * (0.35 + 0.12 * i % 0.5))


def bell(freq, dur=4.0):
    t = S.t(dur)
    x = sum(a * np.sin(2 * np.pi * freq * r * t) * np.exp(-d * t) for r, a, d in ((1, 1, 1.1), (2.76, 0.45, 2.0), (5.4, 0.2, 3.6)))
    return x * np.minimum(t / 0.004, 1)


def score():
    b = bus()
    # the mine: one low D, almost not there
    chord(b, ["D1", "D2"], 0.4, 11.0, 4.0, 2.0, 0.10, 260)
    # the light finds the metal
    chord(b, ["A3", "Bb3"], 7.9, 11.2, 2.2, 1.0, 0.035, 1500)
    put(b, bell(note("D5")), 8.7, 0.05, 0.3)
    put(b, bell(note("Eb5")), 10.0, 0.045, -0.3)
    # the dig: a pulse that climbs every two bars and never settles
    beat = 0.25
    roots = ["D2", "D2", "F2", "E2", "G2", "A2"]
    steps = int((MARKS - DIG) / beat)
    for i in range(steps):
        k = i / steps
        root = roots[min(int(k * len(roots)), len(roots) - 1)]
        f = note(root) * (2 if i % 4 == 2 else 1) * (1.5 if i % 8 == 7 else 1)
        x = strings(f, 0, 0.16, 0.012, 0.10, 500 + 1500 * k, 3)
        put(b, x, DIG + i * beat, 0.10 + 0.13 * k, 0.4 if i % 2 else -0.4)
        if i % 4 == 0:
            put(b, boom(0.9), DIG + i * beat, 0.16 + 0.20 * k)
    for i, names in enumerate((["D2", "A2", "D3"], ["F2", "C3", "F3", "A3"], ["E2", "Bb2", "E3", "G3"], ["A2", "E3", "A3", "Db4", "E4"])):
        s = DIG + i * 2.75
        chord(b, names, s, s + 2.75, 1.0, 0.35, 0.045 + 0.022 * i, 700 + 450 * i)
    # the marks: high, still, close
    chord(b, ["D4", "A4", "E5"], MARKS, REVEAL - 0.3, 1.2, 1.4, 0.022, 2400)
    for i, (nm, at) in enumerate((("D5", 0.3), ("A5", 1.35), ("E5", 2.3), ("Bb5", 3.3), ("A5", 4.1))):
        put(b, bell(note(nm)), MARKS + at, 0.06, (-0.5, 0.4, -0.2, 0.6, 0.0)[i])
    # the Ring whole: everything at once, then the chord loses a voice with every lamp
    put(b, boom(6.0), REVEAL, 0.75)
    ends = [LAMPS[4], LAMPS[3], LAMPS[2], LAMPS[1], LAMPS[0]]
    for nm, g, end in zip(["D2", "A2", "D3", "F3", "A3"], [0.13, 0.11, 0.09, 0.075, 0.06], ends):
        chord(b, [nm], REVEAL, end, 0.35, 0.5, g, 1500)
    chord(b, ["D1", "D2"], REVEAL, LAST, 0.3, 0.25, 0.10, 240)
    chord(b, ["E4"], REVEAL + 2.4, LAMPS[0], 1.6, 0.5, 0.045, 2000)
    # today
    chord(b, ["D2", "A2", "E3"], HALL + 2.0, TITLE, 2.2, 1.2, 0.075, 900)
    put(b, boom(5.0), TITLE, 0.7)
    chord(b, ["D2", "A2", "D3", "F3", "A3", "E4"], TITLE, TITLE + 2.4, 0.25, 2.2, 0.075, 1500)
    put(b, bell(note("D5")), TITLE + 0.05, 0.07, 0.2)
    return b


def foley():
    b = bus()
    for at in (0.875, 2.625, 4.375):
        put(b, pick(), at, 0.34, -0.35)
        put(b, rubble(0.8, 12, 200), at + 0.05, 0.05, -0.35)
    for at in (0.1, 1.989, 3.939):
        put(b, pick(), at, 0.28, 0.4)
        put(b, rubble(0.8, 12, 200), at + 0.05, 0.05, 0.4)
    for _ in range(9):
        put(b, S.hit(0.2, [(rng.uniform(900, 1900), 45, 1.0)], rng) * 0.6, rng.uniform(0.5, 11), 0.10, rng.uniform(-0.8, 0.8))
    # two blows, and the second goes through
    put(b, pick(1.2), FIND + 14 / 24, 0.60, 0.1)
    hit = FIND + 34 / 24
    put(b, pick(1.3), hit, 0.75)
    put(b, ring_voice(8.0), hit, 0.30)
    put(b, rubble(2.4, 80, 80), hit + 0.04, 0.42)
    # the dig, heard as a rhythm
    for i in range(int((MARKS - DIG) / 0.25)):
        k = i / 44
        if rng.random() < 0.45 + 0.3 * k:
            put(b, pick(), DIG + i * 0.25 + rng.uniform(0, 0.02), rng.uniform(0.05, 0.16), rng.uniform(-0.8, 0.8))
        if i % 10 == 4:
            put(b, rubble(1.6, 40, 90), DIG + i * 0.25, 0.10 + 0.08 * k, rng.uniform(-0.6, 0.6))
    # the first work light
    put(b, breaker(), DIG + 2.5, 0.42, -0.6)
    put(b, ring_voice(5.5, 55), MARKS - 0.05, 0.22)
    # a soft brush over the marks
    n = int(5 * SR)
    sweep = S.bp(rng.standard_normal(n), 1800, 6500) * np.maximum(np.sin(2 * np.pi * 0.62 * np.arange(n) / SR), 0) ** 3
    put(b, norm(sweep), MARKS, 0.045, 0.2)
    for i, at in enumerate(LAMPS):
        put(b, lamp_dies(), at - 0.25, 0.26, (-0.6, 0.5, 0.6, -0.4, 0.4)[i])
    put(b, lamp_dies(), LAST - 0.1, 0.16)
    # in the dark the Ring turns over once
    put(b, ring_voice(5.0, 41.2), LAST + 0.05, 0.42)
    for i, at in enumerate(BREAKERS):
        put(b, breaker(), at, 0.60 + 0.08 * i, (-0.6, 0.6, 0.0)[i])
    return b


def beds():
    b = bus()
    for ch in range(2):
        air = S.lp(rng.standard_normal(N), 240)
        b[ch] += norm(air) * curve((0, 0), (1.0, 0.10), (DIG, 0.08), (MARKS, 0.05), (REVEAL, 0.08), (LAST, 0.08), (LAST + 0.6, 0.015), (HALL + 0.4, 0.02), (HALL + 2, 0.09), (TITLE - 0.6, 0.09), (TITLE + 0.6, 0.0))
        vent = S.bp(rng.standard_normal(N), 90, 700)
        b[ch] += norm(vent) * curve((BREAKERS[0], 0), (BREAKERS[2] + 0.6, 0.07), (TITLE - 0.6, 0.07), (TITLE + 0.3, 0))
    hum = sum(np.sin(2 * np.pi * 60 * h * T) / h for h in (1, 2, 4, 6))
    b += 0.022 * hum * curve((BREAKERS[0], 0), (BREAKERS[0] + 0.05, 0.4), (BREAKERS[2] + 0.1, 1), (TITLE - 0.8, 1), (TITLE, 0))
    # generators behind the work lights
    gen = S.lp(signal.sawtooth(2 * np.pi * 47 * T + 0.6 * np.sin(2 * np.pi * 5.3 * T)), 320)
    b += 0.05 * gen * curve((DIG + 2.5, 0), (DIG + 3.2, 1), (MARKS - 0.1, 1), (MARKS, 0.3), (REVEAL, 0.5), (LAMPS[3], 0.5), (LAMPS[4], 0.0))
    return b


def master(x):
    """Balances the mix to be heard next to the game's own sounds, on small speakers too: less deep
    bass, overtones of what is left of it, more body and air, and the quiet parts brought up."""
    def sos(kind, f, order=1):
        return signal.butter(order, f, btype=kind, fs=SR, output="sos")
    x = signal.sosfilt(sos("high", 38, 2), x)
    x = x / np.max(np.abs(x))
    low = signal.sosfilt(sos("low", 160, 2), x)
    grit = signal.sosfilt(sos("band", (180, 1400), 2), np.tanh(low * 9))
    body = signal.sosfilt(sos("band", (350, 3200)), x)
    air = signal.sosfilt(sos("high", 3000), x)
    x = x - 0.72 * low + 0.14 * grit + 2.4 * body + 1.1 * air
    # a slow hand on the level: half way, in dB, from where each moment is to the target
    heard = signal.sosfilt(sos("high", 250, 2), x)
    slow = np.sqrt(signal.sosfiltfilt(sos("low", 0.7), (heard ** 2).mean(0)).clip(1e-7))
    x = x * np.clip((0.17 / slow) ** 0.45, 0.35, 4.0)
    # peaks: rounded off, then held under -1.5 dB
    x = np.tanh(x * 1.15)
    peak = ndimage.maximum_filter1d(np.abs(x).max(0), int(0.006 * SR))
    gain = ndimage.uniform_filter1d(np.minimum(1.0, 0.80 / np.maximum(peak, 1e-6)), int(0.006 * SR))
    return x * gain


def main():
    fx = reverb(foley(), 2.6, 3800, 0.42)
    mus = reverb(score(), 4.2, 3000, 0.50)
    x = master(fx * 1.15 + mus * 1.25 + beds())
    x *= np.minimum(1, (LENGTH - T) / 1.2)
    wavfile.write(sys.argv[1], SR, (x.T * 32767).astype(np.int16))
    for a in range(0, 49, 3):
        s = x[:, a * SR:(a + 3) * SR]
        print("%2d s  peak %.2f  rms %.3f" % (a, np.abs(s).max(), np.sqrt((s * s).mean())))


if __name__ == "__main__":
    main()
