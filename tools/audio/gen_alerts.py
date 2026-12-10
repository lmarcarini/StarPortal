"""Group `alerts`: alarms, notices, pause-reason tones and the time bar clicks.
Run: python3 tools/audio/gen_alerts.py   (seeded; regenerates audio/sfx/alerts/ exactly).
Design: docs/content/m17-sound.md section 4. Late-90s military base: a real horn klaxon, a
wailing siren, teleprinter-era bells, relay-and-toggle clicks. Nothing here is a plain beep.

Intent per sound:
  alert_klaxon      LOOP 1.7 s. Two blasts of a big electro-mechanical horn (rich in odd
                    harmonics, a lazy pitch scoop up at each start, ~380 Hz), a gap, repeat.
  alert_incursion   LOOP 3.2 s. Air-raid siren: pitch winds up 420->880 Hz and back down,
                    buzzy sawtooth through a horn-shaped band-pass. Harsher than the klaxon.
  alert_incursion_warning  three rising alarm bursts (520, 700, 940 Hz), square-ish, urgent.
  alert_distress    four fast radio beeps at 1800 Hz through a narrow radio band-pass.
  alert_good        warm two-note chime, a rising fifth (C5 then G5), bell partials.
  alert_bad         low falling tone, 330 Hz sliding to 175 Hz, dull and heavy.
  alert_notice      one neutral desk-bell ding (1320 Hz, short ring).
  alert_failed      2.8 s low drone: two detuned saws at ~55 Hz, dark, fading out slowly.
  alert_pause_*     One family: soft triangle/bell tones, 0.3-0.7 s, each different in pitch
                    and rhythm so the player learns them:
    document_received   teleprinter bell: two quick high dings (2490 Hz).
    research_done       rising three-note arpeggio C5-E5-G5.
    capacitors_installed  a charging whine sweeping 220->700 Hz ending in one ping (880 Hz).
    incoming_wormhole   alternating "ding-dong" low/high (494/740 Hz) twice.
    generic             a single mid tone (660 Hz): fallback for any other reason.
  time_pause        heavy toggle thrown: low thud plus a steel click (3 takes).
  time_resume       lighter, higher toggle back (3 takes).
  time_speed        small rotary detent tick (3 takes).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import sfxlib as S

G = "alerts"
SR = S.SR


def tone(freq, dur, attack=0.004, release=0.2, partials=(1.0,), curve=4.0):
    """Sum of harmonic partials with an envelope; freq may be a per-sample array."""
    n = int(dur * SR)
    f = np.broadcast_to(np.asarray(freq, dtype=np.float64), (n,))
    ph = np.cumsum(2 * np.pi * f / SR)
    x = sum(a * np.sin((k + 1) * ph) for k, a in enumerate(partials))
    return x * S.env(n, attack, int(release * SR) / SR, curve)


def bell(freq, dur, rng):
    """Struck bell: inharmonic modes, bright strike, ring dies over dur."""
    modes = [(freq, 5.0, 1.0), (freq * 2.76, 9.0, 0.45), (freq * 5.4, 16.0, 0.2)]
    return S.hit(dur, modes, rng, sharp=1.5, jitter=0.0)


def klaxon():
    """Two horn blasts per 1.7 s; odd harmonics for the reedy, nasal horn."""
    buf = np.zeros(int(1.7 * SR))
    for at in (0.0, 0.85):
        n = int(0.6 * SR)
        scoop = 380 * (1 - 0.12 * np.exp(-np.linspace(0, 1, n) * 12))
        x = tone(scoop, 0.6, 0.03, 0.12, (1, 0.0, 0.7, 0.0, 0.5, 0.0, 0.35, 0.0, 0.2), 3.0)
        x = S.bp(x, 250, 3200) * 1.0
        S.place(buf, x, at)
    return buf


def siren():
    """3.2 s wail cycle, up then down; phase-continuous and periodic so the loop is seamless."""
    n = int(3.2 * SR)
    cyc = np.linspace(0, 1, n, endpoint=False)
    f = 420 + 460 * (0.5 - 0.5 * np.cos(2 * np.pi * cyc))
    ph = np.cumsum(2 * np.pi * f / SR)
    x = sum(np.sin(k * ph) / k for k in range(1, 9))
    x = S.bp(x, 300, 3500)
    x *= 0.85 + 0.15 * np.sin(2 * np.pi * 7 * cyc * 3.2)  # horn flutter
    fade = int(0.01 * SR)
    x[:fade] *= np.linspace(0, 1, fade)
    return x


def incursion_warning():
    buf = np.zeros(int(1.0 * SR))
    for i, f in enumerate((520, 700, 940)):
        x = tone(f, 0.24, 0.005, 0.1, (1, 0, 0.5, 0, 0.3), 3.0)
        S.place(buf, x, i * 0.3)
    return buf


def distress():
    buf = np.zeros(int(0.9 * SR))
    for i in range(4):
        S.place(buf, tone(1800, 0.07, 0.003, 0.03, (1, 0.2), 2.0), i * 0.14)
    return S.bp(buf, 1000, 2800)


def good():
    buf = np.zeros(int(1.2 * SR))
    S.place(buf, tone(523, 0.8, 0.005, 0.7, (1, 0.35, 0.15)), 0.0)
    S.place(buf, tone(784, 1.0, 0.005, 0.9, (1, 0.35, 0.15)), 0.18)
    return buf


def bad():
    n = int(0.9 * SR)
    f = 330 * (175 / 330) ** np.linspace(0, 1, n)
    x = tone(f, 0.9, 0.01, 0.5, (1, 0.5, 0.3, 0.15))
    return S.lp(x, 1400)


def notice(rng):
    return bell(1320, 0.7, rng)


def failed(rng):
    n = int(2.8 * SR)
    tt = np.arange(n) / SR
    x = np.zeros(n)
    for f in (55.0, 55.6, 82.5):
        ph = (np.cumsum(np.full(n, f) / SR)) % 1.0
        x += 2 * ph - 1
    x = S.lp(x, 380, 3) * (1 + 0.2 * np.sin(2 * np.pi * 0.7 * tt))
    return x * S.env(n, 0.15, 1.6, 3.0)


def pause_document(rng):
    buf = np.zeros(int(0.5 * SR))
    for at in (0.0, 0.16):
        S.place(buf, bell(2490, 0.3, rng), at)
    return buf


def pause_research():
    buf = np.zeros(int(0.9 * SR))
    for i, f in enumerate((523, 659, 784)):
        S.place(buf, tone(f, 0.45, 0.006, 0.4, (1, 0.25)), i * 0.14)
    return buf


def pause_capacitors():
    buf = np.zeros(int(0.9 * SR))
    n = int(0.4 * SR)
    f = 220 + 480 * np.linspace(0, 1, n) ** 2
    whine = tone(f, 0.4, 0.05, 0.03, (1, 0.5, 0.2), 1.0)
    S.place(buf, whine * 0.6, 0.0)
    S.place(buf, tone(880, 0.5, 0.003, 0.45, (1, 0.3)), 0.4)
    return buf


def pause_incoming():
    buf = np.zeros(int(1.0 * SR))
    for i, f in enumerate((494, 740, 494, 740)):
        S.place(buf, tone(f, 0.28, 0.005, 0.22, (1, 0.4, 0.1)), i * 0.22)
    return buf


def pause_generic():
    return tone(660, 0.4, 0.005, 0.3, (1, 0.3))


def time_pause(rng):
    """Heavy toggle: low thud (housing) then a bright steel click."""
    modes = [(160, 70, 1.0), (520, 120, 0.7), (1700, 260, 0.5), (3900, 500, 0.3)]
    return S.hit(0.14, modes, rng, sharp=1.2, jitter=0.05)


def time_resume(rng):
    modes = [(240, 90, 0.7), (780, 150, 0.7), (2300, 300, 0.6), (4600, 550, 0.35)]
    return S.hit(0.11, modes, rng, sharp=1.4, jitter=0.05)


def time_speed(rng):
    modes = [(1500, 400, 0.8), (3100, 700, 0.5), (700, 200, 0.4)]
    return S.hit(0.05, modes, rng, sharp=2.0, jitter=0.06)


def main():
    out = {
        "alert_klaxon": (klaxon(), 0.8),
        "alert_incursion": (siren(), 0.75),
        "alert_incursion_warning": (incursion_warning(), 0.8),
        "alert_distress": (distress(), 0.7),
        "alert_good": (good(), 0.65),
        "alert_bad": (bad(), 0.7),
        "alert_notice": (notice(S.rng_for("alert_notice")), 0.6),
        "alert_failed": (failed(S.rng_for("alert_failed")), 0.7),
        "alert_pause_document_received": (pause_document(S.rng_for("pd")), 0.6),
        "alert_pause_research_done": (pause_research(), 0.6),
        "alert_pause_capacitors_installed": (pause_capacitors(), 0.6),
        "alert_pause_incoming_wormhole": (pause_incoming(), 0.6),
        "alert_pause_generic": (pause_generic(), 0.6),
    }
    for sid, (x, peak) in out.items():
        path = S.save_ogg(G, sid, 1, x, peak)
        p, r, d = S.report(S.normalise(x, peak))
        assert np.isfinite(x).all() and p < 0.95, sid
        print(f"{sid:36s} peak {p:.2f} rms {r:.3f} {d:.2f}s")
    for sid, fn, peak in (("time_pause", time_pause, 0.8), ("time_resume", time_resume, 0.7),
                          ("time_speed", time_speed, 0.5)):
        for take in (1, 2, 3):
            x = fn(S.rng_for(sid, take))
            S.save_ogg(G, sid, take, x, peak)
            p, r, d = S.report(S.normalise(x, peak))
            assert np.isfinite(x).all() and p < 0.95, sid
        print(f"{sid:36s} peak {p:.2f} rms {r:.3f} {d:.2f}s x3")


if __name__ == "__main__":
    main()
