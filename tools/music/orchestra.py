"""A small sampled orchestra for the music scripts in this folder.

Plays the recorded instruments of VSCO 2 Community Edition (Versilian Studios, CC0) from Python:
notes are written as text, each instrument renders to its own stereo stem, and mixdown() puts
the stems in one hall and masters them into a loop. See README.md for getting the samples.
Needs numpy, scipy and ffmpeg.
"""
import collections
import functools
import glob
import os
import re
import subprocess
import tempfile
import zlib
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from scipy import ndimage, signal
from scipy.io import wavfile

SR = 44100
SAMPLES = os.environ.get("VSCO_DIR", os.path.expanduser("~/vsco-2-ce"))
STEP = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
# at and dur in beats, vel 0..1, swell in dB over the note (+ grows, - fades)
Note = collections.namedtuple("Note", "at dur midi vel swell")
Note.__new__.__defaults__ = (0.0,)


# ---------------------------------------------------------------- writing notes
def midi(name):
    """MIDI number of a name such as F#4 or Bb2 (C4 is middle C)."""
    m = re.fullmatch(r"([A-G])([#b]?)(-?\d)", name)
    return STEP[m[1]] + {"#": 1, "b": -1, "": 0}[m[2]] + 12 * (int(m[3]) + 1)


def line(text, start=0.0, vel=0.6, up=0, swell=0.0, legato=1.0, bar=4.0):
    """Notes from 'F#4:1.5 G4:.5 -:2 | ...': name:beats, '-' is a rest, '|' checks the bar."""
    notes, at = [], start
    for word in text.split():
        if word == "|":
            assert abs((at - start) % bar) < 1e-6, "bar off at beat %g in %s" % (at - start, text)
            continue
        name, beats = word.split(":")
        beats = float(beats)
        if name != "-":
            notes.append(Note(at, beats * legato, midi(name) + up, vel, swell))
        at += beats
    return notes


CHORDS = {"": (0, 4, 7), "m": (0, 3, 7), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "sus": (0, 5, 7),
          "sus2": (0, 2, 7), "add9": (0, 4, 7, 14), "m9": (0, 3, 7, 10, 14), "6": (0, 4, 7, 9), "7": (0, 4, 7, 10),
          "5": (0, 7)}


def chord(name):
    """(bass pitch class, chord pitch classes) of a name such as D, Bm7, G/B."""
    top, _, bass = name.partition("/")
    m = re.fullmatch(r"([A-G][#b]?)(.*)", top)
    root = midi(m[1] + "0") % 12
    return (midi(bass + "0") % 12 if bass else root), [(root + i) % 12 for i in CHORDS[m[2]]]


def changes(text, start=0.0, bar=4.0):
    """[(beat, beats, chord name)] from 'D | G/B | Bm A': the chords of a bar share it equally."""
    out = []
    for i, cell in enumerate(text.split("|")):
        names = cell.split()
        for k, name in enumerate(names):
            out.append((start + bar * i + bar * k / len(names), bar / len(names), name))
    return out


def voicings(prog, low, high, voices):
    """Close voicings inside low..high, each picked to move least from the one before."""
    out, last = [], None
    for _, _, name in prog:
        _, pcs = chord(name)
        tones = [p for p in range(low, high + 1) if p % 12 in pcs]
        best = None
        for i in range(len(tones) - voices + 1):
            v = tones[i:i + voices]
            missing = len(set(pcs[:3]) - {p % 12 for p in v})
            centre = (low + high) / 2 * voices
            move = sum(abs(a - b) for a, b in zip(v, last)) if last else abs(sum(v) - centre)
            cost = move + 0.35 * abs(sum(v) - centre) + 12 * missing
            if best is None or cost < best[0]:
                best = (cost, v)
        last = best[1]
        out.append(last)
    return out


def pad(prog, low, high, voices, vel, swell=0.0):
    """Held chords; a tone two chords share is tied, not struck again."""
    notes, held = [], {}
    for (at, dur, _), v in zip(prog, voicings(prog, low, high, voices)):
        for p in list(held):
            if p not in v:
                s = held.pop(p)
                notes.append(Note(s, at - s, p, vel, swell))
        for p in v:
            if p in held and at + dur - held[p] > 9:
                notes.append(Note(held[p], at - held[p], p, vel, swell))
                held[p] = at
            held.setdefault(p, at)
        end = at + dur
    notes += [Note(s, end - s, p, vel, swell) for p, s in held.items()]
    return notes


def bass(prog, low, vel, swell=0.0, legato=1.0):
    """The bass note of each chord, in the octave from low up; repeated basses are tied."""
    notes = []
    for at, dur, name in prog:
        p = low + (chord(name)[0] - low) % 12
        if notes and notes[-1].midi == p and notes[-1].dur + dur <= 8:
            notes[-1] = notes[-1]._replace(dur=notes[-1].dur + dur)
        else:
            notes.append(Note(at, dur, p, vel, swell))
    return [n._replace(dur=n.dur * legato) for n in notes]


def pattern(prog, low, steps, every, vel, accent=1.25, per=None):
    """An ostinato: steps index the chord tones from low upwards, one every so many beats."""
    notes = []
    for at, dur, name in prog:
        pcs = chord(name)[1]
        tones = [p for p in range(low, low + 30) if p % 12 in pcs]
        n = int(round(dur / every))
        for i in range(n):
            s = steps[i % len(steps)]
            if s is None:
                continue
            strong = i % (per or len(steps)) == 0
            notes.append(Note(at + i * every, every * 0.9, tones[s], min(1, vel * (accent if strong else 1))))
    return notes


def ramp(notes, a, b, start=None, end=None):
    """Scales the dynamics from a to b over the notes: a written crescendo."""
    start = min(n.at for n in notes) if start is None else start
    end = max(n.at for n in notes) if end is None else end
    return [n._replace(vel=min(1.0, n.vel * float(np.interp(n.at, (start, end), (a, b))))) for n in notes]


def shift(notes, beats=0.0, up=0):
    return [n._replace(at=n.at + beats, midi=n.midi + up) for n in notes]


# ---------------------------------------------------------------- the instruments
def glass():
    """The one voice that is not recorded: something between a bowed glass and the Ring, at C4,
    its overtones out of tune with each other and beating slowly."""
    t = np.arange(int(9 * SR)) / SR
    out = []
    for side in (-1, 1):
        x = np.zeros(len(t))
        for r, a, d in ((1, 1, 0.45), (2.01, 0.5, 0.6), (2.76, 0.38, 0.7), (4.07, 0.16, 1.0), (5.41, 0.08, 1.4)):
            for det in (-0.35, 0.4):
                x += a * np.sin(2 * np.pi * (261.63 * r + det * r ** 0.5 + 0.08 * side) * t + 1.7 * r * side) * np.exp(-d * t)
        out.append(x * np.minimum(t / 0.35, 1) ** 2)
    return np.array(out, np.float32)


def read(path):
    """A sample as float stereo (2, n) at SR."""
    if path == "glass":
        return glass()
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).T.astype(np.float32)


@functools.lru_cache(None)
def _weight():
    """Rough loudness weighting: less bass, a little more presence (BS.1770)."""
    return np.array([[1.53512485958697, -2.69169618940638, 1.19839281085285, 1, -1.69065929318241, 0.73248077421585],
                     [1, -2, 1, 1, -1.99004745483398, 0.99007225036621]])


def loudness(x):
    return float(np.sqrt(np.mean(signal.sosfilt(_weight(), x, axis=-1) ** 2)) + 1e-9)


# folder, name pattern, octave offset of the names, held (True) or struck
VOICES = {
    "horn": ("Brass/F Horn/sus", "*", 2, True),
    "horn_st": ("Brass/F Horn/stac", "*", 2, False),
    "trombone": ("Brass/Tenor Trombone/sus", "*", 2, True),
    "trombone_st": ("Brass/Tenor Trombone/stac", "*", 2, False),
    "trumpet": ("Brass/Trumpet/sus", "*", 2, True),
    "trumpet_st": ("Brass/Trumpet/stac", "*", 2, False),
    "tuba": ("Brass/Tuba/sus", "*", 2, True),
    "violins": ("Strings/Violin Section/susVib", "*", 2, True),
    "violas": ("Strings/Viola Section/susvib", "*", 2, True),
    "cellos": ("Strings/Cello Section/susvib", "*", 2, True),
    "basses": ("Strings/Solo Contrabass/SusVib", "*", 2, True),
    "violins_sp": ("Strings/Violin Section/Spic", "*", 2, False),
    "violas_sp": ("Strings/Viola Section/spic", "*", 2, False),
    "cellos_sp": ("Strings/Cello Section/spic", "*", 2, False),
    "basses_sp": ("Strings/Solo Contrabass/Spic", "*", 2, False),
    "flute": ("Woodwinds/Flute/susvib", "*", 2, True),
    "oboe": ("Woodwinds/Oboe/Vib", "*", 2, True),
    "clarinet": ("Woodwinds/Clarinet/susLong", "*", 2, True),
    "harp": ("Strings/Harp", "*", 1, False),
    "glock": ("Percussion/Glock", "*", 2, False),
    "horn_mute": ("Brass/F Horn/mute", "*", 2, True),
    "bassoon": ("Woodwinds/Bassoon/sus", "*", 2, True),
    "violas_tr": ("Strings/Viola Section/trem", "*", 2, True),
    "cellos_tr": ("Strings/Cello Section/trem", "*", 2, True),
}
_TIMPANI = {1: 41.46, 2: 46.8, 3: 49.5, 4: 52.46, 5: 54.6}
_DRUMS = {
    "snare": [("VSCO 1 Percussion/drums/snare/drum3_marching", r"snare3_(ppp|pp|p|mp|f|fff)_"),
              ("VSCO 1 Percussion/drums/snare/drum1", r"snare1_(ppp|pp|p|mp|f|ff|fff)_\d")],
    "tenor": [("VSCO 1 Percussion/drums/tenor/tenor_lower", r"tenor_(pp|mp|mf|f|ff|fff)_")],
    "bassdrum": [("VSCO 1 Percussion/drums/bass", r"bdrum_(pp|p|mp|f|ff|fff)_")],
    "crash": [("VSCO 1 Percussion/varMetal/Cymbals/clash", r"crash_hit_(mp|ff|fff)_loose")],
    "swell": [("VSCO 1 Percussion/varMetal/Cymbals/susp", r"susp_hit_softmall_(roll4)_fff")],
    "ting": [("VSCO 1 Percussion/varMetal/Cymbals/susp", r"susp_hit_softmall_(p|mp|f|ff)\.")],
    "gong": [("VSCO 1 Percussion/varMetal/Gong", r"gong_hit_(p|mp|mf|f|ff|fff)\.")],
}
_LEVELS = {"ppp": 0.08, "pp": 0.18, "p": 0.3, "mp": 0.45, "mf": 0.6, "f": 0.75, "ff": 0.9, "fff": 1.0, "roll4": 1.0}
Sample = collections.namedtuple("Sample", "path midi level")


@functools.lru_cache(None)
def library(voice):
    """Every sample of a voice: path, its pitch, and how hard it was played (0..1)."""
    out = []
    if voice in _DRUMS:
        for folder, rule in _DRUMS[voice]:
            for p in sorted(glob.glob(os.path.join(glob.escape(os.path.join(SAMPLES, folder)), "*.wav"))):
                m = re.search(rule, os.path.basename(p))
                if m:
                    out.append(Sample(p, 60.0, _LEVELS[m[1]]))
    elif voice == "glass":
        out.append(Sample("glass", 60.0, 0.5))
    elif voice in ("timpani", "timpani_roll"):
        sub = "Percussion/Timpani" + ("/Rolls" if voice.endswith("roll") else "")
        for p in sorted(glob.glob(os.path.join(SAMPLES, sub, "Timpani*.wav"))):
            m = re.search(r"Timpani(\d)_\w+?_v(\d)", p)
            out.append(Sample(p, _TIMPANI[int(m[1])], {"1": 0.25, "3": 0.6, "4": 1.0, "5": 1.0}[m[2]]))
    else:
        folder, name, octave, _ = VOICES[voice]
        for p in sorted(glob.glob(os.path.join(SAMPLES, folder, name + ".wav"))):
            m = re.search(r"_([A-G]#?)(\d)(?:_v(\d))?", os.path.basename(p))
            pitch = midi(m[1] + m[2]) + 12 * (octave - 1)
            if voice == "clarinet" and m[1] + m[2] == "F#5":
                pitch -= 1  # the file is named a semitone high
            out.append(Sample(p, float(pitch), int(m[3] or 1)))
        top = max(s.level for s in out)
        out = [s._replace(level=s.level / top) for s in out]
    assert out, "no samples for %s in %s" % (voice, SAMPLES)
    return out


@functools.lru_cache(None)
def sound(path, held):
    """(samples, beat): the sample trimmed at the front and set to a common loudness; beat is
    the time in it, in seconds, that should land on the beat."""
    x = read(path)
    e = ndimage.maximum_filter1d(np.abs(x).max(0), 441)
    e = ndimage.uniform_filter1d(e, 441)
    first = int(np.argmax(e > 0.02 * e.max()))
    x = x[:, max(0, first - 220):]
    e = e[max(0, first - 220):]
    if held:
        body = x[:, int(0.35 * SR):int(2.0 * SR)]
        beat = int(np.argmax(e > 0.45 * np.percentile(e[: 2 * SR], 80)))
        beat = min(beat, int(0.28 * SR))
    else:
        beat = int(np.argmax(e > 0.6 * e.max()))
        body = x[:, beat:beat + int(0.25 * SR)]
    return x * (0.1 / loudness(body)), beat / SR


def pick(voice, pitch, vel, rng, offset=0):
    """The sample nearest in pitch, then in force; offset takes the next pitch along (a second
    player who does not sound like a copy)."""
    lib = library(voice)
    pitches = sorted({s.midi for s in lib}, key=lambda m: abs(m - pitch))
    near = pitches[min(offset, len(pitches) - 1)]
    if abs(near - pitch) > 4.5:
        near = pitches[0]
    group = [s for s in lib if s.midi == near]
    gap = min(abs(s.level - vel) for s in group)
    group = [s for s in group if abs(s.level - vel) <= gap + (0.16 if voice in _DRUMS else 1e-6)]
    return group[rng.integers(len(group))]


def repitch(x, ratio, length):
    """Up to length output samples of x played ratio times as fast."""
    n = min(length, int((x.shape[1] - 4) / ratio))
    if abs(ratio - 1) < 1e-4:
        return x[:, :n].copy()
    at = np.arange(n) * ratio
    return np.stack([ndimage.map_coordinates(ch, [at], order=3, mode="nearest", prefilter=False) for ch in _pre(x)])


_PRE = {}


def _pre(x):
    key = id(x)
    if key not in _PRE:
        _PRE[key] = (x, ndimage.spline_filter1d(x, order=3, axis=1).astype(np.float32))
    return _PRE[key][1]


def stem(voice, notes, bpm, seconds, players=1, spread=0.25, pan=0.0, release=0.35, human=0.008, tone=None, seed=""):
    """Renders notes (in beats) on one voice to stereo. More players double the part from
    neighbouring samples, slightly apart in time, tuning and place."""
    rng = np.random.default_rng(zlib.crc32(("%s:%s" % (voice, seed)).encode()))
    out = np.zeros((2, int(seconds * SR)), np.float32)
    held = voice in VOICES and VOICES[voice][3] or voice == "timpani_roll"
    beat = 60.0 / bpm
    for note in sorted(notes):
        for k in range(players):
            s = pick(voice, note.midi, note.vel, rng, k)
            x, on = sound(s.path, held)
            drum = voice in _DRUMS
            cents = rng.normal(0, 3.0) + (k - (players - 1) / 2) * 5.0
            ratio = 1 + rng.normal(0, 0.012) if drum else 2 ** ((note.midi - s.midi + cents / 100) / 12)
            dur = note.dur * beat
            ring = 0.0 if held else {"harp": 4.0, "glock": 4.0, "timpani": 2.5, "glass": 6.0}.get(voice, 8.0 if drum else 0.6)
            length = int((dur + release + on / ratio + ring) * SR)
            y = repitch(x, ratio, length)
            n = y.shape[1]
            t = np.arange(n) / SR
            env = np.ones(n)
            rel = min(int((release + (ring if not drum else 0)) * SR), n)
            env[n - rel:] = np.cos(np.linspace(0, np.pi / 2, rel)) ** 2
            if note.swell:
                p = np.clip((t - on) / max(dur, 0.1), 0, 1)
                env *= 10 ** (note.swell * (p - 1 if note.swell > 0 else p) / 20)
            gain = 10 ** ((note.vel - 1) * 20 / 20) * (1 + rng.normal(0, 0.04)) / players ** 0.5
            place = np.clip(pan + (k - (players - 1) / 2) * spread, -1, 1)
            left, right = np.cos((place + 1) * np.pi / 4) * 1.414, np.sin((place + 1) * np.pi / 4) * 1.414
            at = int((note.at * beat - on / ratio + rng.normal(0, human) + k * 0.006) * SR)
            if at < 0:
                y, env, at = y[:, -at:], env[-at:], 0
            y = y[:, : out.shape[1] - at]
            if y.shape[1] <= 0:
                continue
            y = y * (env[: y.shape[1]] * gain)
            out[0, at:at + y.shape[1]] += y[0] * left
            out[1, at:at + y.shape[1]] += y[1] * right
    if tone:
        out = signal.sosfilt(signal.butter(1, tone, fs=SR, output="sos"), out, axis=1).astype(np.float32)
    return out


# ---------------------------------------------------------------- hall and master
Part = collections.namedtuple("Part", "voice notes gain wet options")


def part(voice, notes, gain=0.0, wet=0.35, **options):
    """One line of the score: gain in dB, wet the share sent to the hall, options for stem()."""
    return Part(voice, notes, gain, wet, options)


def _render(job):
    p, bpm, seconds, seed = job
    return stem(p.voice, p.notes, bpm, seconds, seed=seed, **p.options) * 10 ** (p.gain / 20)


def perform(parts, bpm, beats, overlap, target, stems=None):
    """Plays the parts once and folds them into a loop. Returns (audio, loop start in seconds):
    the file opens cleanly, runs overlap beats past the end into the opening again, now with the
    ending still ringing under it, and loops back to that same place after its first opening."""
    total = beats * 60 / bpm
    lap = int(overlap * 60 / bpm * SR)
    length = int(total * SR)
    jobs = [(p, bpm, total + overlap * 60 / bpm, "%d" % i) for i, p in enumerate(parts)]
    dry, send = 0, 0
    with ProcessPoolExecutor(os.cpu_count()) as pool:
        for p, x in zip(parts, pool.map(_render, jobs)):
            x = np.pad(x, ((0, 0), (0, max(0, length + lap - x.shape[1]))))[:, : length + lap]
            dry, send = dry + x * (1 - 0.4 * p.wet), send + x * p.wet
            if stems is not None:
                stems.append((p.voice, x))
    x = dry + hall(send)
    x = np.concatenate([x[:, :length], x[:, :lap] + x[:, length:]], axis=1)
    return master(level(x, lap), target), lap / SR


def hall(x, seconds=2.4, seed=7):
    """The wet sound of a large wooden hall: a few early walls, then a tail that darkens."""
    rng = np.random.default_rng(seed)
    n = int(seconds * 1.4 * SR)
    t = np.arange(n) / SR
    out = np.zeros_like(x)
    for ch in range(2):
        ir = np.zeros(n)
        noise = rng.standard_normal(n)
        for lo, hi, decay in ((120, 500, 1.0), (500, 2000, 0.92), (2000, 5000, 0.62), (5000, 11000, 0.34)):
            band = signal.sosfilt(signal.butter(2, (lo, hi), "band", fs=SR, output="sos"), noise)
            ir += band * 10 ** (-3 * t / (seconds * decay))
        ir *= np.minimum(t / 0.045, 1)
        for d, g in ((0.017, 9), (0.029, 7), (0.041, -6), (0.053, 5), (0.071, -4)):
            ir[int((d + 0.003 * ch) * SR)] += g
        ir = np.concatenate([np.zeros(int(0.018 * SR)), ir])
        ir /= np.sqrt(np.sum(ir * ir))
        mix = 0.75 * x[ch] + 0.25 * x[1 - ch]
        out[ch] = signal.oaconvolve(mix, ir)[: x.shape[1]]
    return out


def limit(x, ceiling=0.84):
    """A look-ahead peak limiter."""
    peak = np.abs(x).max(0)
    hold = int(0.006 * SR)
    gain = np.minimum(1, ceiling / np.maximum(ndimage.maximum_filter1d(peak, 2 * hold + 1), 1e-9))
    # recover slowly, then smooth inside the hold window
    down = -np.log(gain)
    a = np.exp(-1 / (0.12 * SR))
    down = np.maximum(down, signal.lfilter([1 - a], [1, -a], down))
    down = ndimage.uniform_filter1d(ndimage.maximum_filter1d(down, hold), hold)
    return np.clip(x * np.exp(-down), -ceiling, ceiling)


def lufs(path):
    """(integrated loudness, true peak) as ffmpeg measures them."""
    log = subprocess.run(["ffmpeg", "-nostats", "-i", path, "-af", "ebur128=peak=true:framelog=quiet", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", log)[-1]), float(re.findall(r"Peak:\s+(-?[\d.]+)", log)[-1])


def level(x, lap, amount=0.35, window=2.5):
    """Rides the fader: brings quiet and loud passages closer by amount (0..1). The gain is worked
    out on the looped part as a circle, so the loop still meets itself exactly."""
    body = signal.sosfilt(_weight(), x[:, lap:], axis=1) ** 2
    slow = np.maximum(body.mean(0)[: body.shape[1] // 441 * 441].reshape(-1, 441).mean(1), 1e-9)
    power = ndimage.gaussian_filter1d(slow, window * 100 / 2, mode="wrap")
    db = -amount * 10 * np.log10(power / power.mean())
    at = (np.arange(x.shape[1]) - lap) % body.shape[1] / 441
    gain = np.interp(at, np.arange(len(db) + 1), np.append(db, db[0]))
    return x * 10 ** (gain / 20)


def master(x, target):
    """Clears the rumble, evens the balance and brings the piece to target LUFS."""
    x = signal.sosfilt(signal.butter(2, 32, "high", fs=SR, output="sos"), x, axis=1)
    # the recordings are close and dark: thin the low mids a little, open the top
    x = x - 0.22 * signal.sosfilt(signal.butter(1, (150, 380), "band", fs=SR, output="sos"), x, axis=1)
    x = x + 0.9 * signal.sosfilt(signal.butter(1, 2600, "high", fs=SR, output="sos"), x, axis=1)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "x.wav")
        for _ in range(3):
            wavfile.write(wav, SR, x.T.astype(np.float32))
            x = limit(x * 10 ** ((target - lufs(wav)[0]) / 20))
    return x


def save_loop(x, path, quality=5):
    """Writes the Ogg the game loops."""
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "x.wav")
        wavfile.write(wav, SR, (np.clip(x, -1, 1).T * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", str(quality), path], check=True)
