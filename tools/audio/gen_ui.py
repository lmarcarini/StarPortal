"""Group `ui`: mechanical interface sounds, late-90s military hardware (modal synthesis).
Run: python3 tools/audio/gen_ui.py   (seeded; writes audio/sfx/ui/<id>_<take>.ogg)
Based on the owner-approved reference/ui_mech.py ("more clicky, more mechanical").
Every sound is a few struck resonances (housing thud low, contact click high); no tones, no
sweeps, no reverb: dry, short, stiff. Intent per sound:
  ui_hover      faint dry plastic tick, 30 ms, peak ~1/3 of a click (must stay subtle)
  ui_click      stiff push-switch: press click + housing thud, lighter release ~55 ms later
  ui_select     heavier relay/breaker latch: low thunk, contact snap, short spring ring
  ui_toggle_on  toggle switch snapping over, brighter and tighter than off
  ui_toggle_off the same switch snapping back: lower, duller, a little softer
  ui_back       lighter, lower click than ui_click, single stroke, no release
  ui_lever      steel lever: 3-4 ratchet ticks, then a solid stop thud
  ui_refused    dull double buzz of a locked switch: two low, damped knocks, no ring
  ui_stone_key  stone-on-bronze knock with a faint resonant ring (alien panel)
  ui_view       rotary selector detent: a rolling tick then a seated click
  ui_paper      teleprinter burst: a short run of dot-matrix/hammer ticks
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import sfxlib as S

SR = S.SR


def buf(dur):
    return np.zeros(int(dur * SR))


def hover(rng):
    return S.hit(0.03, [(4300, 900, 1.0), (6900, 1300, 0.6), (2700, 700, 0.35)], rng, sharp=2)


def click(rng):
    b = buf(0.14)
    press = S.hit(0.08, [(3100, 380, 1.0), (5300, 520, 0.7), (7600, 800, 0.4),
                         (430, 90, 0.9), (980, 140, 0.5)], rng, sharp=1.5)
    rel = S.hit(0.05, [(3600, 500, 0.6), (6100, 700, 0.4), (520, 120, 0.3)], rng, sharp=2)
    S.place(b, press, 0.0)
    S.place(b, rel * 0.45, rng.uniform(0.048, 0.062))
    return b


def select(rng):
    b = buf(0.32)
    thunk = S.hit(0.15, [(170, 40, 1.4), (340, 70, 0.8), (2400, 300, 0.5), (4800, 500, 0.4)],
                  rng, sharp=0.8)
    latch = S.hit(0.10, [(2900, 260, 1.0), (4400, 380, 0.8), (6800, 600, 0.5), (700, 110, 0.5)],
                  rng, sharp=1.6)
    spring = S.hit(0.30, [(2260, 14, 0.06), (3410, 20, 0.04)], rng, jitter=0.01)
    S.place(b, thunk, 0.0)
    S.place(b, latch, rng.uniform(0.022, 0.03))
    S.place(b, spring, 0.025)
    return b


def toggle(rng, on):
    b = buf(0.16)
    k = 1.15 if on else 0.8  # on: higher and brighter; off: lower and duller
    snap = S.hit(0.09, [(2600 * k, 320, 1.0), (4200 * k, 450, 0.7), (6400 * k, 700 * k, 0.35),
                        (360 * k, 80, 1.0), (840 * k, 120, 0.5)], rng, sharp=1.8 if on else 1.2)
    seat = S.hit(0.06, [(1500 * k, 220, 0.5), (240 * k, 70, 0.6)], rng, sharp=1.0)
    S.place(b, snap, 0.0)
    S.place(b, seat * (0.5 if on else 0.4), rng.uniform(0.028, 0.038))
    return b if on else b * 0.85


def back(rng):
    b = buf(0.08)
    S.place(b, S.hit(0.07, [(2300, 330, 1.0), (3900, 430, 0.5), (300, 80, 1.0),
                            (700, 120, 0.4)], rng, sharp=1.2), 0.0)
    return b


def lever(rng):
    b = buf(0.34)
    t = 0.0
    for i in range(4):  # ratchet teeth: tighter and a touch louder as it travels
        tick = S.hit(0.03, [(3400 + 150 * i, 700, 1.0), (5600, 900, 0.5), (1200, 200, 0.4)],
                     rng, sharp=2)
        S.place(b, tick * (0.5 + 0.12 * i), t)
        t += rng.uniform(0.032, 0.042)
    stop = S.hit(0.18, [(120, 38, 1.6), (260, 60, 1.0), (1800, 240, 0.5), (3200, 380, 0.4),
                        (5200, 520, 0.25)], rng, sharp=0.8)
    S.place(b, stop, t + 0.02)
    return b


def refused(rng):
    b = buf(0.22)
    for at in (0.0, rng.uniform(0.085, 0.10)):
        knock = S.hit(0.08, [(210, 60, 1.0), (520, 110, 0.6), (1300, 200, 0.25)], rng, sharp=0.6)
        buzz = S.lp(rng.standard_normal(int(0.07 * SR)), 900) * S.env(int(0.07 * SR), 0.0, 0.07, 6)
        S.place(b, knock, at)
        S.place(b, buzz * 0.12, at)
    return b


def stone_key(rng):
    b = buf(0.3)
    knock = S.hit(0.10, [(520, 120, 1.0), (1150, 160, 0.7), (2300, 260, 0.35), (160, 60, 0.9)],
                  rng, sharp=0.7)
    ring = S.hit(0.30, [(1870, 18, 0.12), (2790, 24, 0.07)], rng, jitter=0.01)
    S.place(b, knock, 0.0)
    S.place(b, ring, 0.004)
    return b


def view(rng):
    b = buf(0.14)
    roll = S.hit(0.04, [(2000, 500, 0.6), (3600, 700, 0.4)], rng, sharp=2)
    seat = S.hit(0.10, [(1400, 250, 0.9), (2900, 350, 0.6), (250, 70, 0.9)], rng, sharp=1.2)
    S.place(b, roll, 0.0)
    S.place(b, roll * 0.7, 0.022)
    S.place(b, seat, 0.05)
    return b


def paper(rng):
    b = buf(0.5)
    t = 0.0
    while t < 0.42:  # print-head hammer strikes, uneven like a teleprinter line
        hit = S.hit(0.02, [(2800, 900, 1.0), (4800, 1200, 0.6), (1000, 300, 0.5)], rng, sharp=2)
        S.place(b, hit * rng.uniform(0.5, 1.0), t)
        t += rng.uniform(0.022, 0.045)
    S.place(b, S.hit(0.1, [(500, 90, 0.8), (1700, 200, 0.4)], rng, sharp=1.0), t + 0.01)  # carriage
    return b


# id: (generator, takes, peak). Hover is about a third of a click's level.
TABLE = {
    "ui_hover": (hover, 3, 0.27),
    "ui_click": (click, 3, 0.80),
    "ui_select": (select, 3, 0.85),
    "ui_toggle_on": (lambda r: toggle(r, True), 3, 0.80),
    "ui_toggle_off": (lambda r: toggle(r, False), 3, 0.70),
    "ui_back": (back, 3, 0.65),
    "ui_lever": (lever, 2, 0.85),
    "ui_refused": (refused, 2, 0.60),
    "ui_stone_key": (stone_key, 2, 0.75),
    "ui_view": (view, 2, 0.50),
    "ui_paper": (paper, 2, 0.45),
}

if __name__ == "__main__":
    for sid, (gen, takes, peak) in TABLE.items():
        for take in range(1, takes + 1):
            x = gen(S.rng_for(sid, take))
            assert np.all(np.isfinite(x))
            path = S.save_ogg("ui", sid, take, x, peak=peak)
            p, rms, dur = S.report(S.normalise(x, peak))
            print("%-18s take %d peak %.2f rms %.3f %.0f ms %d bytes" % (
                sid, take, p, rms, dur * 1000, os.path.getsize(path)))
