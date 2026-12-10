"""Alien gibberish voices: a glottal source through moving formant filters.

A SPECIES sets the language (sounds, syllable shapes, rhythm, voice colour).
A CHARACTER varies it (pitch, vocal tract size, breathiness, speed, seed).
"""
import numpy as np
from scipy import signal
from scipy.io import wavfile
import subprocess, os

SR = 44100
BLOCK = 64
OUT = "/tmp/audio_reference_out"
os.makedirs(OUT, exist_ok=True)

# ---------------------------------------------------------------- species
# vowels: (F1, F2, F3) for an adult male tract. consonants: kind + params.
#   stop:  (burst centre Hz, voiced?)   fric: (centre Hz, width, voiced?)
#   nasal / liquid / trill: formant-ish targets
SPECIES = {
    # Human descendants: warm, soft, flowing; plenty of l, n, s, m.
    "kindred": dict(
        vowels={"a": (730, 1090, 2440), "e": (530, 1840, 2480), "i": (300, 2250, 2950),
                "o": (570, 840, 2410), "u": (320, 920, 2300), "ae": (660, 1720, 2410)},
        onsets={"l": ("liquid", (360, 1300, 2700)), "n": ("nasal", (260, 1100, 2500)),
                "m": ("nasal", (260, 900, 2300)), "s": ("fric", (6000, 3000, False)),
                "sh": ("fric", (3200, 1500, False)), "t": ("stop", (4000, False)),
                "k": ("stop", (2000, False)), "d": ("stop", (3500, True)),
                "v": ("fric", (4500, 3000, True)), "h": ("fric", (1500, 2500, False)),
                "r": ("liquid", (420, 1250, 1700))},
        codas=["n", "l", "s", "m"], coda_p=0.3,
        syl=(0.15, 0.24), word=(1, 3), gap=(0.07, 0.16), sentence=(5, 9),
        intonation="fall", pitch_range=0.22, growl=0.0, drive=0.0, chorus=0.0,
    ),
    # The overlords: deep, guttural, clipped; hard stops, uvular rasp, rolled r.
    "ossar": dict(
        vowels={"a": (650, 1000, 2300), "o": (500, 800, 2300), "u": (330, 750, 2200),
                "schwa": (500, 1350, 2400), "ae": (640, 1500, 2350)},
        onsets={"k": ("stop", (1600, False)), "g": ("stop", (1400, True)),
                "q": ("stop", (1000, False)), "kh": ("fric", (1200, 900, False)),
                "gh": ("fric", (1100, 800, True)), "r": ("trill", (450, 1200, 1700)),
                "d": ("stop", (3000, True)), "z": ("fric", (5000, 2500, True)),
                "t": ("stop", (3800, False)), "m": ("nasal", (250, 900, 2200))},
        codas=["k", "kh", "r", "q", "t"], coda_p=0.55,
        syl=(0.16, 0.26), word=(1, 2), gap=(0.10, 0.22), sentence=(4, 7),
        intonation="flat", pitch_range=0.10, growl=0.45, drive=1.6, chorus=0.0,
    ),
    # The Ring builders: airy, slow, tonal; breath sounds and long gliding vowels.
    "anteri": dict(
        vowels={"i": (300, 2300, 3100), "e": (480, 1950, 2700), "a": (700, 1200, 2600),
                "y": (300, 1700, 2400)},
        onsets={"h": ("fric", (1800, 2500, False)), "f": ("fric", (7000, 4000, False)),
                "s": ("fric", (7500, 3000, False)), "l": ("liquid", (360, 1500, 2800)),
                "y": ("liquid", (280, 2100, 3000)), "": ("none", None)},
        codas=[], coda_p=0.0,
        syl=(0.26, 0.45), word=(1, 2), gap=(0.14, 0.28), sentence=(3, 6),
        intonation="tonal", pitch_range=0.35, growl=0.0, drive=0.0, chorus=0.35,
    ),
}

# ---------------------------------------------------------------- characters
# f0: speaking pitch; tract: formant scale (1.0 adult male, ~1.17 adult female);
# breath 0..1; rate: speed multiplier; jitter: pitch roughness; vib: vibrato depth.
CHARACTERS = [
    ("kindred_elder_man",   "kindred", dict(f0=105, tract=0.97, breath=0.25, rate=0.85, jitter=0.012, vib=0.010, seed=4)),
    ("kindred_young_woman", "kindred", dict(f0=205, tract=1.17, breath=0.30, rate=1.05, jitter=0.006, vib=0.008, seed=21)),
    ("ossar_guard",         "ossar",   dict(f0=82,  tract=0.84, breath=0.10, rate=1.00, jitter=0.020, vib=0.004, seed=8)),
    ("ossar_overseer",      "ossar",   dict(f0=68,  tract=0.80, breath=0.15, rate=0.80, jitter=0.015, vib=0.006, seed=33)),
    ("anteri_presence",     "anteri",  dict(f0=170, tract=1.08, breath=0.65, rate=0.90, jitter=0.004, vib=0.012, seed=5)),
]


# ---------------------------------------------------------------- script
def compose(sp, ch, rng):
    """Build a list of segments: (kind, duration, params)."""
    segs = []
    n_words = rng.integers(*sp["sentence"])
    for w in range(n_words):
        for s in range(rng.integers(sp["word"][0], sp["word"][1] + 1)):
            on = rng.choice(list(sp["onsets"]))
            kind, p = sp["onsets"][on]
            stress = 1.0 if s == 0 else 0.8
            if kind != "none":
                segs.append((kind, cons_len(kind, rng) / ch["rate"], p, stress))
            v = sp["vowels"][rng.choice(list(sp["vowels"]))]
            segs.append(("vowel", rng.uniform(*sp["syl"]) / ch["rate"] * stress, v, stress))
            if sp["codas"] and rng.random() < sp["coda_p"]:
                kind, p = sp["onsets"][rng.choice(sp["codas"])]
                segs.append((kind, cons_len(kind, rng) / ch["rate"], p, stress))
        segs.append(("gap", rng.uniform(*sp["gap"]) / ch["rate"], None, 0))
    return segs


def cons_len(kind, rng):
    return {"stop": rng.uniform(0.05, 0.08), "fric": rng.uniform(0.07, 0.12),
            "nasal": rng.uniform(0.05, 0.08), "liquid": rng.uniform(0.04, 0.07),
            "trill": rng.uniform(0.07, 0.10)}[kind]


# ---------------------------------------------------------------- synthesis
def smooth(x, hz):
    sos = signal.butter(1, hz, fs=SR, output="sos")
    return signal.sosfiltfilt(sos, x)


def glottal(f0):
    """Rosenberg-style glottal flow pulses, differentiated (lip radiation)."""
    ph = np.cumsum(f0 / SR) % 1.0
    tp, tn = 0.42, 0.16
    g = np.where(ph < tp, 0.5 * (1 - np.cos(np.pi * ph / tp)),
                 np.where(ph < tp + tn, np.cos(0.5 * np.pi * (ph - tp) / tn), 0.0))
    return np.diff(g, prepend=0.0) * 40, g


def formant_cascade(x, tracks, bws):
    """Time-varying cascade of resonators, coefficients updated per block."""
    y = x.copy()
    for F, bw in zip(tracks, bws):
        zi = np.zeros(2)
        out = np.empty_like(y)
        for i in range(0, len(y), BLOCK):
            f = F[i]
            r = np.exp(-np.pi * bw / SR)
            a1, a2 = -2 * r * np.cos(2 * np.pi * f / SR), r * r
            out[i:i + BLOCK], zi = signal.lfilter([1 + a1 + a2], [1, a1, a2], y[i:i + BLOCK], zi=zi)
        y = out
    return y


def bandnoise(n, centre, width, rng):
    lo, hi = max(100, centre - width / 2), min(SR / 2 - 500, centre + width / 2)
    return signal.sosfilt(signal.butter(2, [lo, hi], btype="band", fs=SR, output="sos"),
                          rng.standard_normal(n))


def speak(species, ch):
    sp = SPECIES[species]
    rng = np.random.default_rng(ch["seed"])
    segs = compose(sp, ch, rng)
    n = int(sum(s[1] for s in segs) * SR) + int(0.3 * SR)

    F = np.zeros((4, n)); av = np.zeros(n); noise = np.zeros(n)
    trill = np.ones(n); accent = np.zeros(n)
    prev_v = list(sp["vowels"].values())[0]
    i = int(0.05 * SR)
    for kind, d, p, stress in segs:
        k = int(d * SR); sl = slice(i, i + k)
        if kind == "vowel":
            prev_v = p
            F[:3, sl] = np.array(p)[:, None]; F[3, sl] = 3500
            av[sl] = 1.0 * stress; accent[sl] = stress - 0.8
        elif kind == "gap":
            F[:3, sl] = np.array(prev_v)[:, None]; F[3, sl] = 3500
        elif kind in ("nasal", "liquid", "trill"):
            F[:3, sl] = np.array(p)[:, None]; F[3, sl] = 3500
            av[sl] = 0.35 if kind == "nasal" else 0.6
            if kind == "trill":
                trill[sl] = 0.55 + 0.45 * np.sin(2 * np.pi * 26 * np.arange(k) / SR)
        elif kind == "stop":
            centre, voiced = p
            F[:3, sl] = (np.array(prev_v) * [0.6, 1.0, 1.0])[:, None]; F[3, sl] = 3500
            if voiced: av[sl] = 0.15
            b = int(0.6 * k)
            burst = bandnoise(k - b, centre, centre, rng) * np.exp(-np.arange(k - b) / (0.008 * SR))
            noise[i + b:i + k] += burst * 1.4
        elif kind == "fric":
            centre, width, voiced = p
            F[:3, sl] = np.array(prev_v)[:, None]; F[3, sl] = 3500
            if voiced: av[sl] = 0.3
            e = np.sin(np.linspace(0, np.pi, k)) ** 0.7
            noise[sl] += bandnoise(k, centre, width, rng) * e * 0.5
        i += k
    F[:, :int(0.05 * SR)] = F[:, [int(0.05 * SR)]]
    F[:, i:] = F[:, [i - 1]]

    # Coarticulation: formants glide rather than jump; voicing fades in and out.
    F = np.array([smooth(f, 18) for f in F]) * ch["tract"]
    av = np.clip(smooth(av, 30), 0, None)

    # Pitch: declination over the sentence, accents on stressed syllables,
    # slow wander, vibrato and per-cycle jitter so it never sounds machine-steady.
    tt = np.arange(n) / SR; L = tt[-1]
    rngp = sp["pitch_range"]
    if sp["intonation"] == "fall":
        contour = 1 + rngp * (0.5 - tt / L) + 0.6 * rngp * (tt > L * 0.75) * np.sin(np.pi * (tt - L * .75) / (L * .25)) * 0.3
    elif sp["intonation"] == "flat":
        contour = 1 + rngp * (0.3 - 0.6 * tt / L)
    else:  # tonal: each syllable lands on its own pitch level and glides there
        steps = np.repeat(rng.choice([0.85, 1.0, 1.2, 1.4], size=n // int(0.3 * SR) + 1), int(0.3 * SR))[:n]
        contour = smooth(steps, 3)
    contour += smooth(accent, 6) * 0.9 * rngp
    wander = smooth(rng.standard_normal(n), 2) * 3
    f0 = ch["f0"] * contour * (1 + 0.04 * wander + ch["vib"] * np.sin(2 * np.pi * 5.2 * tt)
                               + ch["jitter"] * smooth(rng.standard_normal(n), 80) * 8)

    src, flow = glottal(f0)
    if sp["growl"]:  # period-doubling rasp: every other pulse louder
        half = np.cumsum(f0 / SR) % 2.0 < 1.0
        src *= 1 + sp["growl"] * np.where(half, 1, -1)
    shimmer = 1 + 0.08 * smooth(rng.standard_normal(n), 40) * 5
    breath = rng.standard_normal(n) * (0.15 + flow) * ch["breath"] * 0.6
    voiced = (src * (1 - 0.5 * ch["breath"]) * shimmer + breath) * av * trill

    y = formant_cascade(voiced, F, bws=(80, 100, 140, 220))
    y += signal.lfilter([1, -0.9], [1], noise) * 0.4   # frication enters after the tract
    if sp["chorus"]:  # a second, slightly detuned throat underneath
        d = int(0.011 * SR)
        y = y + sp["chorus"] * np.concatenate([np.zeros(d), y[:-d]]) * np.cos(2 * np.pi * 0.7 * tt)
    if sp["drive"]:
        y = np.tanh(y / np.max(np.abs(y)) * sp["drive"])
    y = signal.sosfilt(signal.butter(2, 60, btype="high", fs=SR, output="sos"), y)
    return y


def save(name, x, peak=0.85):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    wav = os.path.join(OUT, name + ".wav")
    wavfile.write(wav, SR, (x * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav,
                    "-c:a", "libvorbis", "-q:a", "6", wav[:-4] + ".ogg"], check=True)


if __name__ == "__main__":
    for name, species, ch in CHARACTERS:
        save("voice_" + name, speak(species, ch))
