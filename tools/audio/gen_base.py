"""Group `base`: power plants, room power and construction (docs/content/m17-sound.md section 4).

Run: python3 tools/audio/gen_base.py   (seeded: the same files every run)
Then: godot --headless --path . --import, and commit the .ogg and .import files.

Style: an industrial late-90s military base. Diesel/turbine plants, heavy breakers, fluorescent
buzz, drills and welding. Struck things are modal (sfxlib.hit); machinery is harmonic stacks and
filtered noise. Loops are exactly periodic (every partial is a whole number of cycles per loop and
the noise is shaped in the FFT domain) or cross-faded, so they do not click at the seam.

Intent per sound (ask for tweaks by id):
  power_plant_start   starter motor cranking, coughing ignition, engine spools up and settles (2 takes)
  power_plant_stop    engine spools down with a few last knocks (2 takes)
  power_plant_hum     (loop, 4 s) low generator drone: two slightly detuned diesel firing stacks,
                      rumble, a faint turbine whine
  power_room_on       heavy breaker clunk, relay click, fluorescent tubes flickering on (3 takes)
  power_room_off      breaker clunk, tube buzz dying with falling pitch (3 takes)
  power_blackout      big relay drop, whole base winding down, last clunks
  power_brownout      the lights sag: warbling 100 Hz hum dips and recovers
  power_capacitors    rising capacitor charge whine ending in a small relay tick
  build_start         a toolbox set down, then the first hammer blows (2 takes)
  build_loop          (loop, 12 s) distant drilling, hammering and welding crackle, randomised
  build_done          last clank, then a short positive two-tone bell
  build_dig_done      deep blasting rumble, rubble settling
  build_demolish      steel and concrete coming down
  build_door          blast door sliding on a motor and seating with a thud (3 takes)
  base_damage         heavy impact and a spray of sparks (3 takes)
  base_repair         welding sizzle, then a finishing ping and tick (2 takes)
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import sfxlib as S

SR = S.SR
G = "base"


# ---------------------------------------------------------------- building blocks
def pnoise(n, rng, shape):
    """Exactly periodic noise: Gaussian noise shaped by shape(freq) in the FFT domain."""
    spec = np.fft.rfft(rng.standard_normal(n))
    spec *= shape(np.fft.rfftfreq(n, 1 / SR))
    return np.fft.irfft(spec, n)


def seamless(x, xf):
    """Make a loop of len(x) - xf samples by cross-fading the tail onto the head."""
    n = len(x) - xf
    out = x[:n].copy()
    fade = np.linspace(0, 1, xf)
    out[:xf] = out[:xf] * fade + x[n:] * (1 - fade)
    return out


def stack(freq, n_harm, tilt, ph0=0.0):
    """Harmonic stack from a per-sample frequency array (amplitude falls as tilt**k)."""
    ph = 2 * np.pi * np.cumsum(freq) / SR + ph0
    return sum(tilt ** k * np.sin((k + 1) * ph) for k in range(n_harm))


def clunk(rng, low=90.0, size=1.0, dur=0.5):
    """A heavy steel breaker or latch: low body, mid ring, bright strike."""
    modes = [(low, 22, 1.0), (low * 2.7, 35, 0.7), (low * 7.1, 60, 0.45), (low * 14, 110, 0.3)]
    return S.hit(dur, [(f * size, d, a) for f, d, a in modes], rng, sharp=1.5)


def buzz(dur, f=100.0, harm=14):
    """Fluorescent ballast: mains hum with many harmonics."""
    tt = S.t(dur)
    return sum(0.8 ** k * np.sin(2 * np.pi * f * (k + 1) * tt + k) for k in range(harm))


def crackle(n, rng, density, lo=2500):
    """Sparse bright clicks (welding, sparks), high-passed."""
    clicks = (rng.random(n) < density) * rng.standard_normal(n)
    return S.bp(clicks, lo, 14000)


def rumble(n, rng, top, tilt=2.0):
    """Low rumble: noise low-passed near top Hz."""
    return S.lp(rng.standard_normal(n), top, order=int(tilt + 1))


def save(sid, take, x, peak=0.8):
    p, r, d = S.report(S.normalise(x, peak))
    S.save_ogg(G, sid, take, x, peak=peak)
    assert np.isfinite(x).all()
    print(f"{sid}_{take}: {d:.2f}s peak {p:.2f} rms {r:.3f}")


# ---------------------------------------------------------------- plants
def plant_start(rng):
    n = int(3.6 * S.SR)
    tt = np.arange(n) / SR
    # starter motor: whine rising for 1.3 s, with a cranking pulse that speeds up
    crank = np.clip((tt - 0.05) / 1.25, 0, 1)
    whine = np.sin(2 * np.pi * np.cumsum(180 + 420 * crank) / SR) * (tt < 1.4) * 0.2
    pulse = 0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(5 + 9 * crank) / SR)
    chug = S.bp(rng.standard_normal(n), 90, 700) * pulse * (tt < 1.4) * 0.9
    # ignition at 1.35 s: engine rpm ramps 6 -> 24 Hz firing and settles
    ign = np.clip((tt - 1.35) / 1.6, 0, 1)
    f = 6 + 18 * (1 - (1 - ign) ** 2)
    eng = stack(f, 10, 0.78) * np.clip((tt - 1.3) / 0.15, 0, 1)
    eng *= 0.25 + 0.75 * np.clip((tt - 1.3) / 1.4, 0, 1)
    smoke = S.lp(rng.standard_normal(n), 500) * np.clip((tt - 1.3) / 0.4, 0, 1) * 0.8
    whir = np.sin(2 * np.pi * np.cumsum(500 + 900 * ign) / SR) * ign * 0.05  # turbine whine
    x = whine + chug + 0.45 * eng + 0.7 * smoke + whir
    S.place(x, clunk(rng, 70, 1.0, 0.4) * 1.1, 1.3)  # the first big cough
    return x * S.env(n, 0.01, 0.5, 3.0)


def plant_stop(rng):
    n = int(3.0 * S.SR)
    tt = np.arange(n) / SR
    d = np.clip(tt / 2.4, 0, 1)
    f = 24 * (1 - d) ** 1.6 + 3
    eng = stack(f, 9, 0.76) * np.exp(-1.1 * tt)
    wind = S.lp(rng.standard_normal(n), 400) * np.exp(-1.6 * tt) * 0.7
    whir = np.sin(2 * np.pi * np.cumsum(1200 * (1 - d) ** 2 + 80) / SR) * np.exp(-2.0 * tt) * 0.06
    x = 0.5 * eng + wind + whir
    for at, amp in [(1.7, 0.7), (2.15, 0.5), (2.5, 0.35)]:  # last knocks
        S.place(x, clunk(rng, 80, 0.9, 0.35) * amp, at + rng.uniform(-0.03, 0.03))
    return x * S.env(n, 0.01, 0.2, 3.0)


def plant_hum(rng):
    """4 s loop: every sinusoid is a whole number of cycles per 4 s (multiples of 0.25 Hz)."""
    n = 4 * SR
    tt = np.arange(n) / SR
    x = np.zeros(n)
    for f0, amp in [(24.0, 1.0), (24.5, 0.8)]:  # two detuned diesel firing stacks
        for k in range(1, 12):
            x += amp * 0.8 ** k * np.sin(2 * np.pi * f0 * k * tt + k * 1.3)
    x += 0.35 * np.sin(2 * np.pi * 50 * tt)  # generator at mains frequency
    x += 0.12 * np.sin(2 * np.pi * 100 * tt)
    x += 0.05 * np.sin(2 * np.pi * 1403.75 * tt) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.5 * tt))
    rum = pnoise(n, rng, lambda f: 1 / (1 + (f / 140.0) ** 4))
    x += 0.9 * rum / (np.std(rum) + 1e-9) * 0.5
    return x


# ---------------------------------------------------------------- room power
def room_on(rng):
    n = int(1.3 * S.SR)
    x = np.zeros(n)
    S.place(x, clunk(rng, 85 * rng.uniform(0.95, 1.05), 1.0, 0.5), 0.0)
    S.place(x, S.hit(0.1, [(2600, 300, 0.5), (4100, 400, 0.3)], rng), 0.11)  # relay click
    tt = np.arange(n) / SR
    # tubes strike: three flickers, then steady
    gate = np.zeros(n)
    for a, b in [(0.2, 0.24), (0.3, 0.36), (0.45, 0.5)]:
        gate[int(a * SR):int(b * SR)] = 1
    gate[int(0.58 * SR):] = 1
    gate = S.smooth(gate, 150)
    b = buzz(1.3, 100 * rng.uniform(0.99, 1.01), 12)[:n] * gate * 0.09
    b *= np.exp(-1.2 * np.clip(tt - 0.6, 0, None))
    x += b + S.bp(rng.standard_normal(n), 4000, 9000) * gate * 0.01
    return x * S.env(n, 0.002, 0.3, 4.0)


def room_off(rng):
    n = int(1.0 * S.SR)
    tt = np.arange(n) / SR
    x = np.zeros(n)
    S.place(x, clunk(rng, 75 * rng.uniform(0.95, 1.05), 1.0, 0.45) * 0.9, 0.0)
    f = 100 * np.exp(-1.6 * tt)
    dying = stack(f, 8, 0.8) * np.exp(-6.0 * tt) * 0.12
    x += dying * (tt > 0.04)
    return x * S.env(n, 0.002, 0.25, 4.0)


def blackout(rng):
    n = int(4.2 * S.SR)
    tt = np.arange(n) / SR
    x = np.zeros(n)
    S.place(x, clunk(rng, 55, 1.2, 0.9) * 1.3, 0.0)  # the big relay drop
    S.place(x, S.hit(0.15, [(1900, 200, 0.6), (3300, 300, 0.4)], rng), 0.12)
    f = 90 * np.exp(-1.0 * tt)
    x += stack(f, 10, 0.8) * np.exp(-1.0 * tt) * 0.18  # the whole base winding down
    x += S.lp(rng.standard_normal(n), 300) * np.exp(-1.5 * tt) * 0.5
    x += np.sin(2 * np.pi * np.cumsum(900 * np.exp(-1.6 * tt) + 40) / SR) * np.exp(-1.8 * tt) * 0.08
    for at, amp in [(0.9, 0.55), (1.6, 0.4), (2.5, 0.3)]:
        S.place(x, clunk(rng, 70, 0.9, 0.5) * amp, at)
    return x * S.env(n, 0.002, 0.8, 3.0)


def brownout(rng):
    n = int(1.9 * S.SR)
    tt = np.arange(n) / SR
    sag = 1 - 0.7 * np.exp(-((tt - 0.55) / 0.35) ** 2)
    warble = 1 + 0.04 * np.sin(2 * np.pi * 7 * tt) * (1 - sag)
    f = 100 * (0.85 + 0.15 * sag) * warble
    x = stack(f, 12, 0.8) * sag * 0.2
    x += S.bp(rng.standard_normal(n), 3000, 8000) * (1 - sag) * 0.03
    x += rumble(n, rng, 120) * (1 - sag) * 0.8
    return x * S.env(n, 0.04, 0.5, 3.0)


def capacitors(rng):
    n = int(2.2 * S.SR)
    tt = np.arange(n) / SR
    rise = np.clip(tt / 1.8, 0, 1)
    f = 300 * (3600 / 300) ** rise
    x = (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.3 * np.sin(4 * np.pi * np.cumsum(f) / SR))
    x *= rise ** 1.5 * (tt < 1.85) * 0.25
    x += S.bp(rng.standard_normal(n), 5000, 11000) * rise ** 2 * (tt < 1.85) * 0.02
    S.place(x, S.hit(0.3, [(2200, 40, 0.6), (3100, 60, 0.4), (150, 30, 0.5)], rng), 1.87)
    return x * S.env(n, 0.05, 0.25, 4.0)


# ---------------------------------------------------------------- construction
def build_start(rng):
    n = int(1.7 * S.SR)
    x = np.zeros(n)
    S.place(x, S.hit(0.5, [(180, 28, 1.0), (460, 50, 0.7), (1200, 80, 0.4)], rng, 1.2) * 0.8, 0.0)
    for at in [0.65, 0.95, 1.12]:  # first hammer blows, quickening
        at += rng.uniform(-0.02, 0.02)
        S.place(x, S.hit(0.3, [(900, 70, 0.8), (2100, 120, 0.5), (3700, 160, 0.3)], rng, 1.8), at)
    return x * S.env(n, 0.002, 0.3, 4.0)


def build_done(rng):
    n = int(2.0 * S.SR)
    x = np.zeros(n)
    S.place(x, clunk(rng, 110, 1.0, 0.4) * 0.8, 0.0)  # last clank
    for f, at in [(784, 0.35), (1047, 0.62)]:  # short positive two-tone bell
        bell = S.hit(1.2, [(f, 5, 1.0), (f * 2.76, 9, 0.4), (f * 5.4, 18, 0.2)], rng, 0.7, 0.0)
        S.place(x, bell * 0.7, at)
    return x * S.env(n, 0.002, 0.5, 4.0)


def dig_done(rng):
    n = int(3.2 * S.SR)
    tt = np.arange(n) / SR
    x = rumble(n, rng, 110) * np.exp(-1.0 * tt) * 3.0  # deep blast
    x += rumble(n, rng, 600, 1) * np.exp(-3.0 * tt) * 0.8
    x += np.sin(2 * np.pi * 38 * tt) * np.exp(-1.6 * tt) * 0.9
    for at in np.sort(rng.uniform(0.7, 2.8, 14)):  # rubble settling
        amp = 0.5 * np.exp(-0.5 * at) * rng.uniform(0.4, 1.0)
        S.place(x, S.hit(0.15, [(rng.uniform(500, 2400), 120, 1.0)], rng, 2.0) * amp, at)
    return x * S.env(n, 0.005, 0.6, 3.0)


def demolish(rng):
    n = int(3.2 * S.SR)
    tt = np.arange(n) / SR
    x = S.bp(rng.standard_normal(n), 200, 2500) * np.exp(-1.4 * tt) * 0.5
    x += rumble(n, rng, 150) * np.exp(-0.9 * tt) * 2.0
    for at in [0.0, 0.35, 0.8, 1.3]:  # steel and concrete coming down
        at += rng.uniform(0, 0.08)
        amp = rng.uniform(0.6, 1.0) * np.exp(-0.4 * at)
        S.place(x, clunk(rng, rng.uniform(60, 130), 1.0, 0.6) * amp, at)
    for at in np.sort(rng.uniform(1.0, 3.0, 12)):
        S.place(x, S.hit(0.12, [(rng.uniform(700, 3000), 150, 1.0)], rng, 2.0) * 0.25, at)
    return x * S.env(n, 0.003, 0.7, 3.0)


def door(rng):
    n = int(2.0 * S.SR)
    tt = np.arange(n) / SR
    slide = np.clip((tt - 0.05) / 1.2, 0, 1) * (tt < 1.3)
    motor = np.sin(2 * np.pi * np.cumsum(70 + 25 * slide) / SR) * slide * 0.35
    grind = S.bp(rng.standard_normal(n), 150, 900) * slide * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * tt))
    hiss = S.bp(rng.standard_normal(n), 3000, 9000) * np.exp(-8 * np.clip(tt - 0.05, 0, None)) * 0.2
    x = motor + 0.6 * grind + hiss
    S.place(x, clunk(rng, 65 * rng.uniform(0.95, 1.05), 1.1, 0.6) * 1.1, 1.3)  # seating
    return x * S.env(n, 0.01, 0.4, 4.0)


def damage(rng):
    n = int(1.5 * S.SR)
    tt = np.arange(n) / SR
    x = np.zeros(n)
    S.place(x, clunk(rng, 100 * rng.uniform(0.9, 1.1), 1.2, 0.6), 0.0)
    x += crackle(n, rng, 0.015, 3000) * np.exp(-4.0 * tt) * 0.9  # spray of sparks
    x += S.bp(rng.standard_normal(n), 1500, 6000) * np.exp(-14 * tt) * 0.5
    return x * S.env(n, 0.001, 0.4, 4.0)


def repair(rng):
    n = int(2.0 * S.SR)
    tt = np.arange(n) / SR
    live = (tt > 0.05) * (tt < 1.3)
    x = crackle(n, rng, 0.02, 2500) * live
    x += S.bp(rng.standard_normal(n), 800, 5000) * live * 0.08 * (0.7 + 0.3 * np.sin(2 * np.pi * 110 * tt))
    x += np.sin(2 * np.pi * 100 * tt) * live * 0.06
    S.place(x, S.hit(0.5, [(1760, 14, 0.8), (2650, 22, 0.4)], rng, 0.8, 0.0) * 0.6, 1.33)
    S.place(x, S.hit(0.2, [(900, 90, 0.8), (2400, 140, 0.4)], rng), 1.45)
    return x * S.env(n, 0.004, 0.4, 4.0)


# ---------------------------------------------------------------- build loop
def build_loop(rng):
    """12 s loop of distant work: drill bursts, hammering and welding, placed at random."""
    xf = int(1.0 * S.SR)
    n = int(12.0 * S.SR) + xf
    x = np.zeros(n)
    for _ in range(4):  # drilling: a motor whine under 100 Hz chatter in a rock-ish band
        at, dur = rng.uniform(0, 10.5), rng.uniform(0.7, 1.8)
        m = int(dur * SR)
        tt = np.arange(m) / SR
        e = S.env(m, 0.08, 0.2, 3.0)
        chat = S.bp(rng.standard_normal(m), 1800, 4500) * (0.6 + 0.4 * np.sin(2 * np.pi * 95 * tt))
        whine = np.sin(2 * np.pi * np.cumsum(520 + 90 * np.sin(2 * np.pi * 3 * tt)) / SR)
        S.place(x, (chat * 0.6 + whine * 0.25) * e * rng.uniform(0.6, 1.0), at)
    for _ in range(3):  # hammering: a run of 4-7 blows, evenly spaced
        at, gap = rng.uniform(0, 9.5), rng.uniform(0.28, 0.42)
        for k in range(int(rng.integers(4, 8))):
            amp = rng.uniform(0.6, 1.0)
            S.place(x, S.hit(0.25, [(rng.uniform(700, 1100), 70, 0.8), (2300, 130, 0.5)], rng, 1.8) * amp, at + k * gap)
    for _ in range(3):  # welding: crackle with a 100 Hz arc buzz
        at, dur = rng.uniform(0, 10.5), rng.uniform(0.8, 2.0)
        m = int(dur * SR)
        tt = np.arange(m) / SR
        w = crackle(m, rng, 0.012, 2500) + 0.25 * S.bp(rng.standard_normal(m), 800, 4500) * (0.6 + 0.4 * np.sin(2 * np.pi * 100 * tt))
        S.place(x, w * S.env(m, 0.05, 0.25, 3.0) * 0.7, at)
    x = S.lp(x, 6000, 1)  # distant: duller
    x += S.lp(rng.standard_normal(n), 250) * 0.02  # echoing hall air
    return seamless(x, xf)


# ---------------------------------------------------------------- run
SOUNDS = [
    ("power_plant_start", 2, plant_start, 0.85),
    ("power_plant_stop", 2, plant_stop, 0.85),
    ("power_room_on", 3, room_on, 0.8),
    ("power_room_off", 3, room_off, 0.8),
    ("power_blackout", 1, blackout, 0.9),
    ("power_brownout", 1, brownout, 0.7),
    ("power_capacitors", 1, capacitors, 0.7),
    ("build_start", 2, build_start, 0.8),
    ("build_done", 1, build_done, 0.8),
    ("build_dig_done", 1, dig_done, 0.9),
    ("build_demolish", 1, demolish, 0.9),
    ("build_door", 3, door, 0.8),
    ("base_damage", 3, damage, 0.85),
    ("base_repair", 2, repair, 0.7),
]
LOOPS = [("power_plant_hum", plant_hum, 0.6), ("build_loop", build_loop, 0.6)]

if __name__ == "__main__":
    for sid, takes, fn, peak in SOUNDS:
        for take in range(1, takes + 1):
            save(sid, take, fn(S.rng_for(sid, take)), peak)
    for sid, fn, peak in LOOPS:
        save(sid, 1, fn(S.rng_for(sid, 1)), peak)
