"""Gibberish voices: a glottal source through moving formant filters.

Design: docs/content/m17-sound.md section 5. Output: audio/voice/<voice>/<n>.ogg, n = 1..10,
mono 44.1 kHz Ogg q5, 1.5-4 s each. Re-running regenerates the same files (seeded).

A SPECIES sets the language (sounds, syllable shapes, rhythm, voice colour); a VOICE varies it
(pitch, vocal tract size, breathiness, speed, seed). Owner feedback 2026-12-09: the first
version was too fast and robotic and too much like Animal Crossing. So: slow syllables (0.15 s
and up), words and phrases with pauses between them, pitch that drifts, vibrates and jitters
(never steady), formants that glide between sounds, accented syllables, a falling sentence tune.
There is never one blip per letter.

Species: human (new: warm and even, Earth rhythm, always heard over the Radio bus), kindred
(softer, flowing, l/n/s/m), ossar (deep, clipped, growl), anteri (airy, slow, tonal). The
voice "ushen_knock" is no speech but knocking (knocks()).

Run:  python3 tools/audio/voices.py [voice ...]     (no arguments: all voices)
"""
import os
import subprocess
import sys
import tempfile

import numpy as np
from scipy import signal
from scipy.io import wavfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfxlib as S

SR = S.SR
PHRASES = 10
MIN_LEN, MAX_LEN = 1.5, 4.0
OUT_DIR = os.path.join(S.REPO_ROOT, "audio", "voice")

# ---------------------------------------------------------------- species
# vowels: (F1, F2, F3) for an adult male tract. consonants: kind + params.
#   stop:  (burst centre Hz, voiced?)   fric: (centre Hz, width, voiced?)
#   nasal / liquid / trill: formant-ish targets
SPECIES = {
    # Earth speech: even and warm, mixed consonants, a gentle accent on the first syllable.
    # Heard over the radio, so the rhythm matters more than the sounds.
    "human": dict(
        vowels={"a": (730, 1090, 2440), "e": (530, 1840, 2480), "i": (300, 2250, 2950),
                "o": (570, 840, 2410), "u": (320, 920, 2300), "ae": (660, 1720, 2410),
                "schwa": (500, 1500, 2500)},
        onsets={"l": ("liquid", (360, 1300, 2700)), "n": ("nasal", (260, 1100, 2500)),
                "m": ("nasal", (260, 900, 2300)), "s": ("fric", (6000, 3000, False)),
                "t": ("stop", (4000, False)), "k": ("stop", (2000, False)),
                "d": ("stop", (3500, True)), "b": ("stop", (800, True)),
                "p": ("stop", (900, False)), "r": ("liquid", (420, 1250, 1700)),
                "w": ("liquid", (300, 700, 2300)), "h": ("fric", (1500, 2500, False)),
                "f": ("fric", (5500, 3500, False))},
        codas=["n", "t", "s", "d", "m", "k"], coda_p=0.45,
        syl=(0.13, 0.22), word=(1, 3), gap=(0.09, 0.2), sentence=(5, 10),
        intonation="fall", pitch_range=0.26, growl=0.0, drive=0.0, chorus=0.0,
    ),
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

# ---------------------------------------------------------------- voices
# f0: speaking pitch; tract: formant scale (1.0 adult male, ~1.17 adult female);
# breath 0..1; rate: speed multiplier (below 1 is slower); jitter: pitch roughness;
# vib: vibrato depth; seed: the voice's own random stream.
VOICES = {
    "human_male":     ("human",   dict(f0=112, tract=1.00, breath=0.18, rate=0.88, jitter=0.010, vib=0.008, seed=61)),
    "human_female":   ("human",   dict(f0=205, tract=1.17, breath=0.24, rate=0.92, jitter=0.007, vib=0.008, seed=62)),
    "kindred_elder":  ("kindred", dict(f0=105, tract=0.97, breath=0.25, rate=0.85, jitter=0.012, vib=0.010, seed=4)),
    "kindred_female": ("kindred", dict(f0=205, tract=1.17, breath=0.30, rate=1.00, jitter=0.006, vib=0.008, seed=21)),
    "ossar_warden":   ("ossar",   dict(f0=68,  tract=0.80, breath=0.15, rate=0.80, jitter=0.015, vib=0.006, seed=33)),
    "ossar_guard":    ("ossar",   dict(f0=82,  tract=0.84, breath=0.10, rate=0.95, jitter=0.020, vib=0.004, seed=8)),
    "anteri":         ("anteri",  dict(f0=170, tract=1.08, breath=0.65, rate=0.90, jitter=0.004, vib=0.012, seed=5)),
}


# ---------------------------------------------------------------- script
def cons_len(kind, rng):
    return {"stop": rng.uniform(0.05, 0.08), "fric": rng.uniform(0.07, 0.12),
            "nasal": rng.uniform(0.05, 0.08), "liquid": rng.uniform(0.04, 0.07),
            "trill": rng.uniform(0.07, 0.10)}[kind]


def word_segments(sp, ch, rng):
    """The segments (kind, duration, params, stress) of one word of 1..n syllables."""
    segs = []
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
    return segs


def compose(sp, ch, rng, target):
    """Words and pauses until the phrase is about target seconds long (the last pause is cut)."""
    segs, total = [], 0.0
    while total < target:
        for seg in word_segments(sp, ch, rng):
            segs.append(seg)
            total += seg[1]
        gap = ("gap", rng.uniform(*sp["gap"]) / ch["rate"], None, 0)
        segs.append(gap)
        total += gap[1]
    while segs and segs[-1][0] == "gap":
        segs.pop()
    return segs


# ---------------------------------------------------------------- synthesis
def tract_targets(segs, sp, n):
    """Per-sample formant tracks F (4 x n), voicing av, noise, trill, accent from the script."""
    F = np.zeros((4, n)); av = np.zeros(n); noise = np.zeros(n)
    trill = np.ones(n); accent = np.zeros(n)
    prev_v = list(sp["vowels"].values())[0]
    lead = int(0.05 * SR)
    i = lead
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
            if voiced:
                av[sl] = 0.15
            b = int(0.6 * k)
            burst = S.band_noise(k - b, centre, centre, RNG[0]) * np.exp(-np.arange(k - b) / (0.008 * SR))
            noise[i + b:i + k] += burst * 1.4
        elif kind == "fric":
            centre, width, voiced = p
            F[:3, sl] = np.array(prev_v)[:, None]; F[3, sl] = 3500
            if voiced:
                av[sl] = 0.3
            e = np.sin(np.linspace(0, np.pi, k)) ** 0.7
            noise[sl] += S.band_noise(k, centre, width, RNG[0]) * e * 0.5
        i += k
    F[:, :lead] = F[:, [lead]]
    F[:, i:] = F[:, [i - 1]]
    return F, av, noise, trill, accent


def pitch_track(sp, ch, rng, n, accent):
    """f0 per sample: sentence tune, accents, slow wander, vibrato and per-cycle jitter."""
    tt = np.arange(n) / SR; L = tt[-1]
    rngp = sp["pitch_range"]
    if sp["intonation"] == "fall":
        contour = 1 + rngp * (0.5 - tt / L)
    elif sp["intonation"] == "flat":
        contour = 1 + rngp * (0.3 - 0.6 * tt / L)
    else:  # tonal: each syllable lands on its own pitch level and glides there
        steps = np.repeat(rng.choice([0.85, 1.0, 1.2, 1.4], size=n // int(0.3 * SR) + 1), int(0.3 * SR))[:n]
        contour = S.smooth(steps, 3)
    contour = contour + S.smooth(accent, 6) * 0.9 * rngp
    wander = S.smooth(rng.standard_normal(n), 2) * 3
    return ch["f0"] * contour * (1 + 0.04 * wander + ch["vib"] * np.sin(2 * np.pi * 5.2 * tt)
                                 + ch["jitter"] * S.smooth(rng.standard_normal(n), 80) * 8)


RNG = [None]  # the generator of the phrase being made (consonant noise draws from it)


def speak(species, ch, seed, target):
    """One phrase of about target seconds for voice settings ch, from the given seed."""
    sp = SPECIES[species]
    rng = np.random.default_rng(seed)
    RNG[0] = rng
    segs = compose(sp, ch, rng, target)
    n = int(sum(s[1] for s in segs) * SR) + int(0.3 * SR)
    F, av, noise, trill, accent = tract_targets(segs, sp, n)

    # Coarticulation: formants glide rather than jump; voicing fades in and out.
    F = np.array([S.smooth(f, 18) for f in F]) * ch["tract"]
    av = np.clip(S.smooth(av, 30), 0, None)
    f0 = pitch_track(sp, ch, rng, n, accent)

    src, flow = S.glottal(f0)
    if sp["growl"]:  # period-doubling rasp: every other pulse louder
        half = np.cumsum(f0 / SR) % 2.0 < 1.0
        src *= 1 + sp["growl"] * np.where(half, 1, -1)
    shimmer = 1 + 0.08 * S.smooth(rng.standard_normal(n), 40) * 5
    breath = rng.standard_normal(n) * (0.15 + flow) * ch["breath"] * 0.6
    voiced = (src * (1 - 0.5 * ch["breath"]) * shimmer + breath) * av * trill

    y = S.formant_cascade(voiced, F, bws=(80, 100, 140, 220))
    y += signal.lfilter([1, -0.9], [1], noise) * 0.4   # frication enters after the tract
    if sp["chorus"]:  # a second, slightly detuned throat underneath
        d = int(0.011 * SR)
        tt = np.arange(n) / SR
        y = y + sp["chorus"] * np.concatenate([np.zeros(d), y[:-d]]) * np.cos(2 * np.pi * 0.7 * tt)
    if sp["drive"]:
        y = np.tanh(y / np.max(np.abs(y)) * sp["drive"])
    y = signal.sosfilt(signal.butter(2, 60, btype="high", fs=SR, output="sos"), y)
    return trim(y)


def knocks(index):
    """The Ushen's hail: three knocks of wood on stone, a pause, three more, heard down a stone
    hall. Not speech: they never speak near a Ring (docs/content/first-contact.md)."""
    rng = np.random.default_rng(7000 + index)
    beat, pause = rng.uniform(0.36, 0.42), rng.uniform(0.75, 0.9)
    times = [0.05 + beat * k for k in range(3)]
    times += [times[-1] + pause + beat * k for k in range(3)]
    y = np.zeros(int((times[-1] + 0.75) * SR))
    modes = [(165, 22, 1.0), (330, 30, 0.6), (610, 45, 0.35), (1250, 80, 0.15)]
    for at in times:
        S.place(y, S.hit(0.6, modes, rng, sharp=0.7, jitter=0.03) * rng.uniform(0.85, 1.0), at)
    hall = rng.standard_normal(int(0.5 * SR)) * np.exp(-np.arange(int(0.5 * SR)) / (0.11 * SR))
    far = S.lp(signal.fftconvolve(y, hall)[: len(y)], 1800)
    return y / np.max(np.abs(y)) + 0.35 * far / np.max(np.abs(far))


def trim(y):
    """Cut the tail silence, keeping 120 ms of ring-out."""
    loud = np.nonzero(np.abs(y) > 0.02 * np.max(np.abs(y)))[0]
    return y[: min(len(y), loud[-1] + int(0.12 * SR))]


def phrase(name, index):
    """Phrase index (0..9) of voice name: a per-phrase seed, a target length 1.5..4 s and a
    slightly different speed and pitch, so no two phrases are alike."""
    species, ch = VOICES[name]
    mix = np.random.default_rng(ch["seed"] * 1000 + index)
    # compose() overshoots its target by about half a second (it ends on a whole word)
    target = 0.9 + 2.3 * (index / (PHRASES - 1)) + mix.uniform(-0.2, 0.2)
    target = float(np.clip(target, 0.8, 3.3))
    varied = dict(ch, rate=ch["rate"] * mix.uniform(0.94, 1.06), f0=ch["f0"] * mix.uniform(0.96, 1.04))
    for attempt in range(8):  # keep the length inside 1.5..4 s
        y = speak(species, varied, ch["seed"] * 1000 + index + attempt * 97, target)
        if MIN_LEN + 0.05 <= len(y) / SR <= MAX_LEN - 0.05:
            return y
        target *= 0.9 if len(y) / SR > MAX_LEN - 0.05 else 1.15
    raise RuntimeError(f"{name} phrase {index}: no length inside {MIN_LEN}-{MAX_LEN} s")


def save(name, index, y):
    """Write audio/voice/<name>/<index+1>.ogg (peak 0.8, mono, q5, 15 ms fade in and out)."""
    y = S.normalise(y, 0.8, fade_s=0.02)
    f = int(0.015 * SR)
    y[:f] *= np.linspace(0, 1, f)
    path = os.path.join(OUT_DIR, name, f"{index + 1}.ogg")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "x.wav")
        wavfile.write(wav, SR, (y * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-ac", "1",
                        "-c:a", "libvorbis", "-q:a", "5", path], check=True)
    return path


if __name__ == "__main__":
    for voice in (sys.argv[1:] or [*VOICES, "ushen_knock"]):
        for k in range(PHRASES):
            y = knocks(k) if voice == "ushen_knock" else phrase(voice, k)
            peak, rms, secs = S.report(y)
            assert np.isfinite(y).all()
            path = save(voice, k, y)
            print(f"{voice}/{k + 1}: {secs:.2f} s rms {rms:.3f} {os.path.getsize(path)} B")
