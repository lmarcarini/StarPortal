"""Comms sounds: call rings, answer/end clicks, missed tone, radio squelch and static.

Design: docs/content/m17-sound.md section 4 (Comms). Output: audio/sfx/comms/<id>_<n>.ogg.
Seeded: re-running regenerates the same files. Run: python3 tools/audio/gen_comms.py

Each sound and what it should sound like:
  call_ring_phone_1  (loop, 4.0 s) 90s secure-line desk phone: a double ring, each ring a
                     warble of two electronic tones (about 480 and 620 Hz, 22 times a second),
                     then a long gap. Ends in silence so it loops cleanly.
  call_ring_link_1   (loop, 4.2 s) the Ring's own call: soft bronze bell chimes, inharmonic,
                     a rising fifth, long tails that pulse, then quiet. Alien, not a telephone.
  call_answer_1..2   a plastic handset lifted: dull thunk, a small spring knock, then a
                     quarter-second of faint line hiss opening.
  call_end_1..2      the line closing: a short hiss cut off, a lighter plastic click.
  call_missed_1      a dead line: three falling low tones, 0.9 s, flat and dull.
  radio_in_1..3      radio squelch: a crackle burst, a tiny carrier tone, a short static tail.
  radio_static_1..2  (4.5 s) quiet band-limited static, faded in and out, under radio voices.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfxlib as S

GROUP = "comms"


def warble(dur, f_a, f_b, rate=22.0):
    """Two tones switched at `rate` Hz (a soft electronic ringer), with a small ring-in/out."""
    tt = S.t(dur)
    gate = (np.sin(2 * np.pi * rate * tt) > 0).astype(float)
    gate = S.smooth(gate, 400)
    tone = np.sin(2 * np.pi * f_a * tt) * gate + np.sin(2 * np.pi * f_b * tt) * (1 - gate)
    tone += 0.25 * np.sin(2 * np.pi * 2 * f_a * tt) * gate
    return tone * S.env(len(tt), 0.01, 0.05, curve=3.0)


def ring_phone(take):
    buf = np.zeros(int(4.0 * S.SR))
    for at in (0.0, 0.95):
        S.place(buf, warble(0.7, 480, 620), at)
    return buf


def ring_link(take):
    rng = S.rng_for("call_ring_link", take)
    buf = np.zeros(int(4.2 * S.SR))
    base = 392.0  # G4; each chime is a bell of inharmonic partials
    modes = [(base, 2.2, 1.0), (base * 2.76, 3.0, 0.45), (base * 5.4, 5.0, 0.22),
             (base * 8.93, 8.0, 0.1)]
    for at, ratio, level in ((0.0, 1.0, 1.0), (0.55, 1.5, 0.85), (1.1, 1.5, 0.5)):
        scaled = [(f * ratio, d, a * level) for f, d, a in modes]
        chime = S.hit(2.6, scaled, rng, sharp=0.6, jitter=0.0)
        # a slow pulse in the tail: the call "breathes"
        chime *= 0.8 + 0.2 * np.sin(2 * np.pi * 3.0 * S.t(2.6))
        S.place(buf, chime, at)
    buf[-int(0.5 * S.SR):] *= np.linspace(1, 0, int(0.5 * S.SR))
    return buf


def hiss(dur, rng, level=1.0):
    """Faint line noise: band-limited to the telephone band."""
    return S.bp(rng.standard_normal(int(dur * S.SR)), 300, 3400) * level


def call_answer(take):
    rng = S.rng_for("call_answer", take)
    buf = np.zeros(int(0.5 * S.SR))
    thunk = S.hit(0.2, [(180, 40, 1.0), (420, 70, 0.5), (1300, 110, 0.25)], rng, sharp=0.5)
    S.place(buf, thunk, 0.0)
    S.place(buf, S.hit(0.12, [(900, 90, 0.5), (2300, 160, 0.25)], rng), 0.09)
    line = hiss(0.28, rng, 0.05) * S.env(int(0.28 * S.SR), 0.08, 0.1)
    S.place(buf, line, 0.2)
    return buf


def call_end(take):
    rng = S.rng_for("call_end", take)
    buf = np.zeros(int(0.35 * S.SR))
    S.place(buf, hiss(0.1, rng, 0.05) * S.env(int(0.1 * S.SR), 0.0, 0.05), 0.0)
    S.place(buf, S.hit(0.2, [(240, 55, 0.8), (650, 90, 0.35), (1700, 140, 0.15)], rng, 0.6), 0.1)
    return buf


def call_missed(take):
    buf = np.zeros(int(1.0 * S.SR))
    for i, f in enumerate((420, 360, 300)):
        tt = S.t(0.22)
        tone = np.sin(2 * np.pi * f * tt) + 0.3 * np.sin(2 * np.pi * 2 * f * tt)
        S.place(buf, S.lp(tone, 1800) * S.env(len(tt), 0.01, 0.06), i * 0.28)
    return buf


def radio_in(take):
    rng = S.rng_for("radio_in", take)
    n = int(0.55 * S.SR)
    buf = np.zeros(n)
    crackle = rng.standard_normal(int(0.12 * S.SR)) * np.exp(-np.arange(int(0.12 * S.SR)) / (0.03 * S.SR))
    S.place(buf, S.bp(crackle, 400, 5000) * 1.0, 0.0)
    tt = S.t(0.08)
    S.place(buf, 0.18 * np.sin(2 * np.pi * (1500 + 120 * take) * tt) * S.env(len(tt), 0.005, 0.03), 0.05)
    tail = S.bp(rng.standard_normal(int(0.3 * S.SR)), 500, 4000)
    tail *= 0.25 * S.env(len(tail), 0.0, 0.3, curve=3.0)
    S.place(buf, tail, 0.12)
    return buf


def radio_static(take):
    rng = S.rng_for("radio_static", take)
    n = int(4.5 * S.SR)
    x = S.bp(rng.standard_normal(n), 350, 3800)
    x *= 0.6 + 0.4 * S.smooth(rng.standard_normal(n), 6) * 6  # slow flutter of the level
    x *= np.clip(S.smooth(rng.standard_normal(n), 3) * 4 + 1, 0.2, 1.6)
    ticks = (rng.random(n) < 0.0004) * rng.standard_normal(n) * 6  # sparse crackle
    x = x / (np.std(x) + 1e-9) + S.bp(ticks, 800, 6000)
    return x * S.env(n, 0.25, 0.35, curve=3.0)


SOUNDS = {
    "call_ring_phone": (ring_phone, 1, 0.8),
    "call_ring_link": (ring_link, 1, 0.8),
    "call_answer": (call_answer, 2, 0.8),
    "call_end": (call_end, 2, 0.7),
    "call_missed": (call_missed, 1, 0.7),
    "radio_in": (radio_in, 3, 0.7),
    "radio_static": (radio_static, 2, 0.5),
}


if __name__ == "__main__":
    for sound_id, (make, takes, peak) in SOUNDS.items():
        for take in range(1, takes + 1):
            x = make(take)
            assert np.isfinite(x).all(), sound_id
            path = S.save_ogg(GROUP, sound_id, take, x, peak=peak)
            p, rms, secs = S.report(S.normalise(x, peak))
            print(f"{sound_id}_{take}: {secs:.2f} s peak {p:.2f} rms {rms:.3f} {os.path.getsize(path)} B")
