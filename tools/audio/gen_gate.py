"""Group `gate`: every sound of the Ring (docs/content/m17-sound.md section 4, Gate).

Run: python3 tools/audio/gen_gate.py   (seeded, regenerates the same files)
Writes audio/sfx/gate/<id>_<take>.ogg. Starting point: tools/audio/reference/synth.py
(portal_open / portal_close); everything here is heavier and more mechanical: steel bolts,
hydraulics, big power surges, saturated sub. Late-90s military sci-fi, not cartoon sparkle:
no bright bells, no musical intervals; rings are inharmonic steel modes and mostly low.

Intent of each sound (ask the owner-facing tweaks by id):
- gate_seal (3 takes): a heavy bolt slamming home in a steel housing. A two-step ratchet
  tick, then a low thud (sub sweep ~120 -> 55 Hz) with a short inharmonic steel ring and a
  dull noise slap. The driver plays it a little higher for every seal.
- gate_seal_final (2): the 8th seal, CAIRN's mark: the clunk an octave down and doubled, a
  servo whirr winding up, then a massive lock-in slam and boom.
- gate_incoming_seal (3): the same clunk seen from the far side: colder (higher, more
  metallic modes, less thud), shorter, so eight in a row sound hurried.
- gate_dial_hum (loop, 2 s): rising-pitch machine hum: 55 Hz sawish stack, gear ratchet at
  12 Hz, a faint turbine whine. Periodic by construction (whole cycles), so it loops clean.
  The driver raises its pitch as seals lock.
- gate_open (2): the burst. Surge pulses speeding up under a rising noise charge, a crack,
  a whoosh that closes down, a saturated sub boom with a pitch drop, steel ring and a
  settling shimmer that hands over to the horizon loop.
- gate_horizon (loop, 3 s): the event horizon: a low shimmering hum, slow beating pair of
  tones, water-like filtered noise, a quiet high shimmer. Periodic, loops clean.
- gate_close (2): the horizon collapses: hum sliding down, noise sucked inward, a heavy
  thump and a bolt clunk as the Ring settles.
- gate_dial_fail (2): the dial fails: power-down whine falling over a second, buzz, then
  the seals releasing as a ratchet clatter that slows and dies, one dull thunk at the end.
- gate_fail_* (1 each): the Ring showing why a dial failed, timed to HorizonFailure:
  no_answer: water creeping in, the eighth bolt trying five times, then the water sliding back;
  no_charge: a hum that sags and stutters as the light browns out, dying in a relay's click;
  overload: mains buzz at one pitch and tearing arcs, thicker and thicker, then the breakers'
  bang and a few sparks (no rising tone);
  blocked: the wormhole opening, three huge blows on something solid, stone settling, the drain.
- gate_shutter_close (1) / gate_shutter_open (1): a heavy iron slab on hydraulics: hiss,
  low grinding rumble, then a slam (close) or a latch release and soft stop (open).
- gate_step_through (2): someone crossing the horizon: a splash-like noise sweep with
  bubbling chirps and a low whump.
- gate_drone_launch (1): a small electric motor spooling up with a rising whine, then
  shooting through the horizon as a lighter splash.
- gate_drone_flight (loop, 12 s): the Drone in the air, heard from its own camera: four small
  ducted rotors that never quite agree, leaning into turns, with wind over the microphone.
"""
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import sfxlib as S
from scipy.io import wavfile

SR = S.SR
GROUP = "gate"


# ---------------------------------------------------------------- helpers
def sat(x, drive=2.0):
    """Soft saturation: grit and weight."""
    return np.tanh(x * drive) / np.tanh(drive)


def chirp(f):
    """Sine from a per-sample frequency array."""
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def pnoise(n, lo, hi, rng):
    """Periodic (loopable) band noise: filtered in the frequency domain."""
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    mask = np.clip((f - lo) / (lo * 0.3 + 1), 0, 1) * np.clip((hi - f) / (hi * 0.3 + 1), 0, 1)
    return np.fft.irfft(spec * mask, n)


def decay(n, rate, start=0.0):
    """exp(-rate * t) from `start` seconds, zero before."""
    tt = np.arange(n) / SR - start
    return np.where(tt >= 0, np.exp(-rate * np.clip(tt, 0, None)), 0.0)


def click(buf, at, rng, amp=1.0, lo=1200, hi=6000):
    """A short metallic tick placed in buf."""
    n = int(0.012 * SR)
    x = S.bp(rng.standard_normal(n), lo, hi) * np.exp(-np.arange(n) / (n / 6))
    S.place(buf, x * amp, at)


STEEL = [(180, 14, 0.7), (310, 18, 0.6), (587, 26, 0.45), (941, 38, 0.3),
         (1480, 55, 0.18), (2310, 80, 0.08)]
COLD = [(520, 30, 0.6), (1130, 40, 0.5), (1870, 55, 0.35), (2790, 80, 0.2)]


def thud(dur, f_hi, f_lo, rate, sweep=30.0, amp=1.0):
    """Sub thud: a sine falling from f_hi to f_lo, dying at exp(-rate t)."""
    tt = S.t(dur)
    return chirp(f_lo + (f_hi - f_lo) * np.exp(-tt * sweep)) * np.exp(-tt * rate) * amp


def slam(dur, rng, scale=1.0, ring=1.0, boom=1.0):
    """A heavy bolt hitting its seat: ratchet ticks, thud, steel ring, dull slap."""
    n = int(dur * SR)
    out = np.zeros(n)
    click(out, 0.0, rng, 0.35)
    click(out, 0.038 + rng.uniform(-0.004, 0.004), rng, 0.5)
    t0 = 0.085
    body = thud(dur - t0, 120 * scale, 55 * scale, 11, 28, 1.1 * boom)
    modes = [(f * scale, d, a) for f, d, a in STEEL]
    metal = S.hit(dur - t0, modes, rng, sharp=1.0, jitter=0.05) * 0.9 * ring
    slap = S.bp(rng.standard_normal(n), 400, 2500) * decay(n, 40, 0.0) * 0.25
    S.place(out, sat(body + metal, 1.6), t0)
    out += S.lp(slap, 3000)
    return out


# ---------------------------------------------------------------- sounds
def gate_seal(take):
    rng = S.rng_for("gate_seal", take)
    return S.lp(slam(0.75, rng, scale=1.0 + 0.06 * (take - 2)), 7000)


def gate_seal_final(take):
    rng = S.rng_for("gate_seal_final", take)
    n = int(1.6 * SR)
    out = np.zeros(n)
    S.place(out, slam(0.9, rng, scale=0.5, ring=1.1, boom=1.2) * 0.8, 0.0)
    # servo whirr winding up between the two blows
    tt = S.t(0.24)
    whirr = (chirp(180 + 700 * (tt / 0.24) ** 2) + 0.4 * chirp(360 + 1400 * (tt / 0.24) ** 2))
    S.place(out, whirr * S.env(len(tt), 0.03, 0.05, 3) * 0.28, 0.32)
    # the lock: a bigger slam, lower, with a deep boom
    S.place(out, slam(1.2, rng, scale=0.42, ring=1.3, boom=1.6), 0.56)
    S.place(out, thud(1.0, 70, 32, 5, 14, 1.2), 0.64)
    return S.lp(sat(out, 1.4), 6500)


def gate_incoming_seal(take):
    rng = S.rng_for("gate_incoming_seal", take)
    n = int(0.42 * SR)
    out = np.zeros(n)
    click(out, 0.0, rng, 0.5, 2500, 9000)
    modes = [(f * (1 + 0.03 * (take - 2)), d, a) for f, d, a in COLD]
    S.place(out, S.hit(0.4, modes, rng, sharp=1.5, jitter=0.05) * 0.8, 0.012)
    S.place(out, thud(0.3, 150, 85, 22, 40, 0.55), 0.012)
    return S.lp(sat(out, 1.5), 9000)


def gate_dial_hum():
    rng = S.rng_for("gate_dial_hum", 1)
    n = 2 * SR
    tt = np.arange(n) / SR
    stack = sum(np.sin(2 * np.pi * 55 * k * tt + k) / k ** 1.3 for k in range(1, 13))
    stack = S.lp(sat(stack * (1 + 0.15 * np.sin(2 * np.pi * 3 * tt)), 2.2), 2500)
    gear = np.zeros(n)
    for i in range(24):  # 12 Hz ratchet, whole cycles per loop
        click(gear, i / 12, rng, 0.25, 500, 2500)
    gear = gear[:n]
    whine = np.sin(2 * np.pi * 440 * tt) * (0.5 + 0.5 * np.sin(2 * np.pi * 1 * tt)) * 0.06
    air = pnoise(n, 150, 900, rng) * 0.25
    return stack * 0.7 + gear * 0.6 + whine + air / (np.std(air) * 8 + 1e-9)


def gate_horizon():
    rng = S.rng_for("gate_horizon", 1)
    n = 3 * SR
    tt = np.arange(n) / SR
    low = np.sin(2 * np.pi * 80 * tt) + 0.7 * np.sin(2 * np.pi * (80 + 1 / 3) * tt)
    low += 0.45 * np.sin(2 * np.pi * 120 * tt + 1) + 0.25 * np.sin(2 * np.pi * (240 + 2 / 3) * tt)
    low *= 1 + 0.25 * np.sin(2 * np.pi * (4 / 3) * tt)
    water = pnoise(n, 250, 1800, rng)
    water = water / (np.std(water) + 1e-9) * (0.3 + 0.15 * np.sin(2 * np.pi * (2 / 3) * tt))
    shimmer = sum(np.sin(2 * np.pi * f * tt + p + 0.8 * np.sin(2 * np.pi * v * tt))
                  for f, p, v in [(931, 0.3, 1 / 3), (1307, 1.9, 2 / 3), (1721, 4.0, 1.0),
                                  (2203, 2.2, 4 / 3)]) * 0.045
    return S.lp(low * 0.5 + water + shimmer, 3500)


def gate_open(take):
    rng = S.rng_for("gate_open", take)
    d, tb = 3.8, 1.55
    n = int(d * SR)
    tt = np.arange(n) / SR
    k = np.clip(tt / tb, 0, 1)
    # charge: surge pulses speeding up under a rising noise sweep and a climbing hum
    rate = 8 + 30 * k ** 2
    pulses = (np.sin(2 * np.pi * np.cumsum(rate) / SR) > 0.6).astype(float)
    pulses = S.smooth(pulses, 200)
    noise = rng.standard_normal(n)
    charge = np.zeros(n)
    hop = 512
    for i in range(0, n - hop, hop):
        lo = 70 + 1800 * min(1.0, i / n / (tb / d)) ** 2
        seg = S.bp(noise[max(0, i - 2048):i + hop], lo, lo * 2.4)[-hop:]
        charge[i:i + hop] = seg
    ramp = np.clip(tt / tb, 0, 1) ** 2 * (tt < tb)
    hum = chirp(55 + 110 * k ** 2) * 0.5 + chirp(110 + 220 * k ** 2) * 0.25
    pre = (charge * 1.0 * (0.4 + 0.6 * pulses) + hum) * ramp
    # the burst
    after = np.clip(tt - tb, 0, None) * (tt >= tb)
    crack = S.bp(rng.standard_normal(n), 1500, 9000) * np.exp(-after * 60) * (tt >= tb) * 1.4
    whoosh_f = 4500 * np.exp(-after * 3) + 350
    whoosh = np.zeros(n)
    for i in range(int(tb * SR), n - hop, hop):
        f = whoosh_f[i]
        whoosh[i:i + hop] = S.lp(noise[max(0, i - 2048):i + hop], f, 2)[-hop:]
    whoosh *= np.exp(-after * 2.6) * (tt >= tb) * 2.4
    boom = chirp(36 + 40 * np.exp(-after * 7)) * np.exp(-after * 2.2) * (tt >= tb) * 2.2
    ring = np.zeros(n)
    S.place(ring, S.hit(2.0, [(92, 3.5, 1), (141, 4, 0.7), (233, 6, 0.5), (402, 10, 0.3)],
                        rng, jitter=0.03) * 0.5, tb)
    shimmer = (chirp(np.full(n, 83.0)) * 0.6 + chirp(np.full(n, 160.0)) * 0.3
               + chirp(np.full(n, 1210.0)) * 0.05 * (1 + np.sin(2 * np.pi * 5 * tt)))
    settle = shimmer * np.clip((tt - tb - 0.15) / 0.7, 0, 1) * 0.55 * np.exp(-np.clip(tt - 3.0, 0, None) * 1.5)
    return S.lp(sat(pre * 0.8 + crack + whoosh + boom + ring + settle, 1.3), 9000)


def gate_close(take):
    rng = S.rng_for("gate_close", take)
    d, tt_ = 2.0, 1.05
    n = int(d * SR)
    tt = np.arange(n) / SR
    f = 200 * np.exp(-tt * 2.3) + 28
    ph = 2 * np.pi * np.cumsum(f) / SR
    hum = (np.sin(ph) + 0.5 * np.sin(1.5 * ph) + 0.3 * np.sin(2.01 * ph)) * np.exp(-tt * 1.7)
    suck = S.bp(rng.standard_normal(n), 250, 3000) * np.clip(tt / 0.8, 0, 1) ** 3 * (tt < tt_)
    surge = np.sin(2 * np.pi * np.cumsum(10 + 22 * np.clip(tt / tt_, 0, 1)) / SR) > 0.5
    surge = S.smooth(surge.astype(float), 150) * (tt < tt_) * suck
    out = hum * 0.6 + suck * 0.6 + surge * 0.4
    S.place(out, thud(0.9, 90, 38, 9, 18, 2.0), tt_)
    S.place(out, slam(0.8, rng, scale=0.7, boom=0.5) * 0.7, tt_ + 0.12)
    return S.lp(sat(out, 1.4), 8000)


def gate_dial_fail(take):
    rng = S.rng_for("gate_dial_fail", take)
    d = 2.0
    n = int(d * SR)
    tt = np.arange(n) / SR
    f = 620 * np.exp(-tt * 2.9) + 45
    whine = chirp(f) * np.exp(-tt * 1.3) * 0.7
    buzz = sat(chirp(f * 0.25 + 30), 3) * np.exp(-tt * 1.8) * 0.4
    out = whine + buzz
    clatter = np.zeros(n)
    at, gap, amp = 0.35, 0.045, 0.5
    for _ in range(14):  # seals releasing: slowing, fading ratchet
        click(clatter, at, rng, amp, 700, 4500)
        at += gap
        gap *= 1.16
        amp *= 0.9
    out += clatter
    S.place(out, thud(0.5, 80, 40, 12, 18, 0.9), at + 0.05)
    return S.lp(sat(out, 1.2), 7500)


def water(n, rng, lo=250, hi=1800):
    """Restless water: band noise swelling and sinking."""
    tt = np.arange(n) / SR
    wash = 0.6 + 0.25 * np.sin(2 * np.pi * 1.3 * tt) + 0.15 * np.sin(2 * np.pi * 3.1 * tt + 1)
    return S.bp(rng.standard_normal(n), lo, hi) * wash


def ramp(tt, a, b):
    """0 before a, 1 after b, smooth between."""
    x = np.clip((tt - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def gate_fail_no_answer():
    rng = S.rng_for("gate_fail_no_answer", 1)
    n = int(4.4 * SR)
    tt = np.arange(n) / SR
    level = ramp(tt, 0, 1.4) * (1 - ramp(tt, 2.5, 3.7))
    hum = sat(chirp(62 + 26 * level + 3 * np.sin(2 * np.pi * 0.9 * tt)), 2.5) * 0.30
    out = (water(n, rng) * 0.9 + hum) * level
    for at in (0.0, 0.8, 1.6, 2.4):  # the eighth bolt slips off its seat
        S.place(out, slam(0.4, rng, scale=1.25, ring=0.7, boom=0.4) * 0.55, at)
        click(out, at + 0.32, rng, 0.45, 900, 5000)
    for i in range(7):  # the seals letting go, one by one
        click(out, 2.6 + i * 0.17, rng, 0.5 - 0.03 * i, 700, 4500)
    S.place(out, thud(0.6, 75, 38, 9, 16, 0.8), 3.8)
    return S.lp(sat(out, 1.3), 7500)


def gate_fail_no_charge():
    rng = S.rng_for("gate_fail_no_charge", 1)
    n = int(4.2 * SR)
    tt = np.arange(n) / SR
    level = ramp(tt, 0, 0.9) * (1 - ramp(tt, 1.0, 3.5) * 0.9) * (1 - ramp(tt, 3.4, 3.6))
    # the same stutter the light has (HorizonFailure._brown_out)
    wave = np.sin(tt * 23) * np.sin(tt * 9.7) + 0.6 * np.sin(tt * 41)
    level = level * (1 - 0.8 * ramp(wave, 0.35, 0.6) * ramp(tt, 0.7, 1.2))
    f = 88 * (1 - 0.55 * ramp(tt, 0.9, 3.5))
    out = sat(chirp(f) + 0.5 * chirp(f * 2.01) + 0.25 * chirp(f * 5.02), 2.5) * level * 0.8
    out += water(n, rng, 200, 1100) * level * 0.5
    click(out, 3.6, rng, 0.8, 900, 5000)
    S.place(out, thud(0.5, 90, 45, 14, 20, 0.6), 3.61)
    return S.lp(sat(out, 1.2), 6000)


def gate_fail_overload():
    """Electricity only: no note rises (owner: the first take's climbing tone went "whooop")."""
    rng = S.rng_for("gate_fail_overload", 1)
    n = int(3.4 * SR)
    tt = np.arange(n) / SR
    climb = ramp(tt, 0.2, 1.9)
    live = 1 - ramp(tt, 1.99, 2.01)
    # mains buzz at one pitch: it gets louder and rougher, never higher
    mains = sum(np.sin(2 * np.pi * 60 * k * tt + k * k) / k ** 0.6 for k in range(2, 40, 2))
    gate = 0.55 + 0.45 * S.lp(rng.choice([0.0, 1.0], n // 900 + 1).repeat(900)[:n], 60)
    out = S.bp(sat(mains, 1.5), 110, 5000) * gate * (0.05 + 0.15 * climb) * live
    # fine sizzle, made of single sparks and not of a steady hiss
    sparks = rng.standard_normal(n) * (rng.random(n) < 0.004 + 0.03 * climb)
    out += S.bp(sparks, 1800, 11000) * (0.4 + 0.7 * climb) * live
    # the arcs: the lightning takes a new shape 14 times a second (horizon_water.gdshaderinc)
    for step in range(5, 28):
        at = step / 14
        force = 0.35 + 0.65 * min(1.0, at / 1.7)
        if rng.random() > 0.45 + 0.5 * force:
            continue
        m = int(rng.uniform(0.05, 0.13) * SR)
        teeth = np.zeros(m)  # a burst of re-strikes at uneven gaps: the tearing of an arc
        k = 0
        while k < m:
            teeth[k] = rng.uniform(0.4, 1.0) * rng.choice([-1, 1])
            k += int(SR * rng.uniform(0.0008, 0.005))
        tear = S.bp(teeth, 500, 10000) * 8 + S.bp(teeth, 150, 900) * 6
        S.place(out, tear * decay(m, 16) * force, at)
        crack = S.bp(rng.standard_normal(int(0.02 * SR)), 1200, 12000)
        S.place(out, crack * decay(len(crack), 260) * 1.3 * force, at)
    # the breakers: one huge crack and a steel bang, then nothing but falling sparks
    crack = rng.standard_normal(int(0.3 * SR))
    S.place(out, S.bp(crack, 300, 11000) * decay(len(crack), 28) * 2.6, 2.0)
    S.place(out, slam(1.0, rng, scale=0.6, ring=0.9, boom=0.6) * 0.8, 1.93)
    for i in range(9):
        click(out, 2.3 + i * 0.09 + rng.uniform(0, 0.06), rng, 0.3 - 0.03 * i, 3000, 11000)
    return S.lp(sat(out, 1.5), 12000)


def gate_fail_blocked():
    rng = S.rng_for("gate_fail_blocked", 1)
    n = int(4.8 * SR)
    tt = np.arange(n) / SR
    level = ramp(tt, 0, 1.0) * (1 - ramp(tt, 3.2, 4.2))
    out = water(n, rng, 200, 1800) * level * (1 - 0.6 * ramp(tt, 1.2, 2.5)) * 0.8
    out += sat(chirp(58 + 22 * level), 2.5) * level * 0.3
    stone = [(74, 7, 1.0), (131, 9, 0.7), (207, 13, 0.45), (333, 20, 0.25)]
    for at, amp in ((1.2, 0.8), (1.85, 1.0), (2.5, 1.25)):
        S.place(out, thud(0.9, 85, 34, 6, 18, 1.5 * amp), at)
        S.place(out, S.hit(1.0, stone, rng, sharp=0.6, jitter=0.03) * 1.1 * amp, at)
        slap = S.lp(rng.standard_normal(int(0.25 * SR)), 900) * decay(int(0.25 * SR), 22)
        S.place(out, slap * amp * 0.9, at)
    for i in range(9):  # grit running down
        click(out, 2.75 + i * 0.09 + rng.uniform(0, 0.05), rng, 0.2 - 0.015 * i, 400, 2200)
    S.place(out, thud(0.6, 70, 36, 8, 14, 0.8), 4.1)
    return S.lp(sat(out, 1.4), 6500)


def gate_shutter_close():
    rng = S.rng_for("gate_shutter_close", 1)
    n = int(1.7 * SR)
    tt = np.arange(n) / SR
    hiss = S.bp(rng.standard_normal(n), 2500, 9000) * S.env(n, 0.05, 0.7, 2.5) * (tt < 0.9) * 0.35
    rumble = S.lp(rng.standard_normal(n), 220, 3) * S.env(n, 0.1, 0.5, 2) * (tt < 0.9) * 4.0
    grind = S.bp(rng.standard_normal(n), 120, 600) * (0.5 + 0.5 * np.sin(2 * np.pi * 7 * tt)) \
        * (tt < 0.9) * 0.5
    out = hiss + rumble + grind
    S.place(out, slam(0.8, rng, scale=0.55, ring=1.2, boom=1.5), 0.88)
    return S.lp(sat(out, 1.3), 8000)


def gate_shutter_open():
    rng = S.rng_for("gate_shutter_open", 1)
    n = int(1.5 * SR)
    tt = np.arange(n) / SR
    out = np.zeros(n)
    S.place(out, slam(0.5, rng, scale=1.1, ring=0.6, boom=0.5) * 0.7, 0.0)  # latch release
    m = (tt > 0.18) & (tt < 1.1)
    hiss = S.bp(rng.standard_normal(n), 2500, 9000) * S.env(n, 0.1, 0.5, 2.5) * m * 0.3
    rumble = S.lp(rng.standard_normal(n), 200, 3) * S.env(n, 0.15, 0.5, 2) * m * 3.5
    grind = S.bp(rng.standard_normal(n), 120, 600) * (0.5 + 0.5 * np.sin(2 * np.pi * 6 * tt)) \
        * m * 0.45
    out += hiss + rumble + grind
    S.place(out, thud(0.4, 90, 50, 14, 20, 0.6), 1.05)  # soft stop
    return S.lp(sat(out, 1.2), 8000)


def splash(dur, rng, bright=1.0, boom=1.0):
    n = int(dur * SR)
    tt = np.arange(n) / SR
    out = np.zeros(n)
    hop = 512
    noise = rng.standard_normal(n)
    sweep = np.zeros(n)
    for i in range(0, n - hop, hop):
        c = (500 + 3000 * np.exp(-tt[i] * 5)) * bright
        sweep[i:i + hop] = S.bp(noise[max(0, i - 2048):i + hop], c * 0.6, c * 1.6)[-hop:]
    out += sweep * np.exp(-tt * 5) * 1.2
    for _ in range(14):  # bubbles
        at = rng.uniform(0.05, dur * 0.6)
        f0 = rng.uniform(300, 1200)
        bt = S.t(0.06)
        b = chirp(f0 * (1 + 3 * bt)) * np.exp(-bt * 60)
        S.place(out, b * rng.uniform(0.1, 0.35) * np.exp(-at * 3), at)
    out += thud(dur, 110, 55, 7, 25, 0.9 * boom)
    return out


def gate_step_through(take):
    rng = S.rng_for("gate_step_through", take)
    return S.lp(sat(splash(1.1, rng, 1.0 + 0.15 * take), 1.3), 8000)


def gate_drone_launch():
    rng = S.rng_for("gate_drone_launch", 1)
    n = int(1.9 * SR)
    tt = np.arange(n) / SR
    k = np.clip(tt / 1.0, 0, 1)
    f = 90 + 800 * k ** 1.5
    motor = (chirp(f) + 0.5 * chirp(2 * f) + 0.25 * chirp(3 * f)) * 0.5
    motor = sat(motor, 1.8) * np.clip(tt / 0.15, 0, 1) * np.exp(-np.clip(tt - 1.0, 0, None) * 4)
    whine = chirp(f * 4) * 0.08 * (tt < 1.1)
    out = motor + whine + S.lp(rng.standard_normal(n), 900) * 0.15 * k * (tt < 1.1)
    S.place(out, splash(0.8, rng, 1.3, 0.6) * 0.7, 1.0)
    return S.lp(out, 8000)


def gate_drone_flight():
    """Periodic over its length: every tone and sway completes whole cycles."""
    secs = 12
    rng = S.rng_for("gate_drone_flight", 1)
    n = secs * SR
    tt = np.arange(n) / SR

    def sway(cycles, phase):
        return np.sin(2 * np.pi * cycles * tt / secs + phase)

    lean = 0.6 * sway(2, 0.4) + 0.4 * sway(5, 1.9)
    out = np.zeros(n)
    for k, blade in enumerate((168.0, 173.0, 179.0, 184.0)):
        side = 1 if k % 2 else -1
        sway_f = 1 + 0.035 * side * lean + 0.012 * sway(7 + k, k) + 0.006 * sway(23 + 4 * k, 2 * k)
        turns = np.cumsum(blade * sway_f) / SR
        turns *= round(turns[-1]) / turns[-1]
        ph = 2 * np.pi * turns
        rotor = sum(a * np.sin(h * ph + h * k) for h, a in ((1, 1.0), (2, 0.7), (3, 0.45), (4, 0.3), (6, 0.16), (8, 0.08)))
        whine = 0.10 * np.sin(14 * ph) + 0.05 * np.sin(21 * ph + k)
        chop = 0.75 + 0.25 * np.sin(ph)
        air = pnoise(n, 600, 5200, rng) * chop
        out += (0.8 + 0.2 * side * lean) * (rotor * 0.34 + whine + 0.30 * air / np.std(air))
    wind = pnoise(n, 90, 900, rng)
    gust = 0.55 + 0.25 * sway(3, 0.7) + 0.2 * sway(4, 2.6)
    out = out / np.std(out) + 0.45 * gust * wind / np.std(wind)
    return sat(out / np.max(np.abs(out)), 1.6)


# ---------------------------------------------------------------- output
def save_loop(sound_id, samples, peak):
    """Like S.save_ogg without the end fade, so the loop point does not click."""
    x = np.nan_to_num(samples)
    x = x - np.mean(x)
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    path = S.out_path(GROUP, sound_id, 1)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "x.wav")
        wavfile.write(wav, SR, (x * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-ac", "1",
                        "-c:a", "libvorbis", "-q:a", "5", path], check=True)
    return path, x


ONE_SHOTS = [
    ("gate_seal", 3, gate_seal, 0.85),
    ("gate_seal_final", 2, gate_seal_final, 0.95),
    ("gate_incoming_seal", 3, gate_incoming_seal, 0.8),
    ("gate_open", 2, gate_open, 0.95),
    ("gate_close", 2, gate_close, 0.9),
    ("gate_dial_fail", 2, gate_dial_fail, 0.8),
    ("gate_fail_no_answer", 1, lambda t: gate_fail_no_answer(), 0.8),
    ("gate_fail_no_charge", 1, lambda t: gate_fail_no_charge(), 0.75),
    ("gate_fail_overload", 1, lambda t: gate_fail_overload(), 0.9),
    ("gate_fail_blocked", 1, lambda t: gate_fail_blocked(), 0.95),
    ("gate_shutter_close", 1, lambda t: gate_shutter_close(), 0.9),
    ("gate_shutter_open", 1, lambda t: gate_shutter_open(), 0.8),
    ("gate_step_through", 2, gate_step_through, 0.8),
    ("gate_drone_launch", 1, lambda t: gate_drone_launch(), 0.75),
]
LOOPS = [("gate_dial_hum", gate_dial_hum, 0.6), ("gate_horizon", gate_horizon, 0.5), ("gate_drone_flight", gate_drone_flight, 0.7)]


def main():
    for sound_id, takes, fn, peak in ONE_SHOTS:
        for take in range(1, takes + 1):
            x = fn(take)
            path = S.save_ogg(GROUP, sound_id, take, x, peak=peak)
            p, rms, secs = S.report(S.normalise(x, peak))
            print(f"{sound_id}_{take}: peak {p:.2f} rms {rms:.3f} {secs:.2f}s "
                  f"{os.path.getsize(path) // 1024} KB nan={bool(np.isnan(x).any())}")
    for sound_id, fn, peak in LOOPS:
        path, x = save_loop(sound_id, fn(), peak)
        p, rms, secs = S.report(x)
        print(f"{sound_id}_1: peak {p:.2f} rms {rms:.3f} {secs:.2f}s "
              f"{os.path.getsize(path) // 1024} KB seam jump {abs(x[0] - x[-1]):.3f}")


if __name__ == "__main__":
    main()
