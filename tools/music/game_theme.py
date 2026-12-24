"""The music under play: "Standing Orders", a driving piece in C minor and E flat major.

    VSCO_DIR=/path/to/vsco-2-ce python3 tools/music/game_theme.py [full.ogg quiet.ogg]

The base at work: low strings keep an even march going underneath, horns and trombones carry the
tunes, and the field drums come and go. It steps back twice, for the cellos and for the Ring (two
chords that do not belong together, with the menu theme's seven-note call on bells), and opens
into E flat major in the middle. The owner's notes on the first version (2026-12-24): no long
high violins, nothing that sounds Celtic, not so calm. So the violins only play short notes, and
there is no harp or flute.

It is rendered twice, bar for bar the same: in full, and toned down for a base without power (a
lone horn, a clarinet, cellos and a soft pulse; no brass choir, no field drums). The game plays
both at once and moves between them on a bar line.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import menu_theme as M  # noqa: E402
import orchestra as O  # noqa: E402

BPM = 100
BARS = 120
TUNES = 7  # the first parts of the score carry the tunes, the rest accompany
START, ORDERS, REPLY, CELLOS, MARCH, RING, BUILD, FULL, CLOSE = (4 * b for b in (0, 8, 24, 40, 56, 72, 88, 96, 112))

ORDERS_TUNE = """C4:1.5 D4:.5 Eb4:1 G4:1 | Ab4:2 G4:1 F4:1 | Eb4:1.5 F4:.5 G4:1 Bb4:1 | F4:1 D4:1 B3:2
 | C4:1.5 D4:.5 Eb4:1 G4:1 | C5:2 Ab4:1 Eb4:1 | F4:1.5 G4:.5 Ab4:1 F4:1 | G4:3 -:1"""
ORDERS_CHORDS = "Cm | Fm/Ab | Eb | G/B | Cm | Ab | Db/F | Gsus G"
REPLY_TUNE = """Eb4:1 C4:1 Ab4:2 | F4:1.5 G4:.5 F4:1 D4:1 | D4:1 G4:2 Bb4:1 | G4:2 Eb4:2
 | F4:1.5 G4:.5 Ab4:1 C5:1 | Db5:2 C5:1 Ab4:1 | Bb4:1.5 Ab4:.5 F4:2 | G4:2 D4:1 B3:1"""
REPLY_CHORDS = "Ab | Bb | Gm | Cm | Fm | Db | Bb | G"
CELLO_TUNE = """C4:2 Eb4:1 C4:1 | Bb3:3 G3:1 | Ab3:1.5 Bb3:.5 C4:1 F3:1 | G3:3 -:1
 | C4:2 Eb4:2 | F4:2 Eb4:1 Db4:1 | C4:1.5 Bb3:.5 Ab3:1 F3:1 | G3:2 B3:2"""
CELLO_CHORDS = "Ab | Eb/G | Fm | G | Ab | Db | Fm | G"
MARCH_TUNE = """Eb4:1.5 F4:.5 G4:1 Bb4:1 | C5:2 Bb4:1 Ab4:1 | Bb4:1.5 Ab4:.5 F4:1 D4:1 | Eb4:3 -:1
 | G4:1.5 Ab4:.5 Bb4:1 Eb5:1 | Db5:2 Bb4:1 Gb4:1 | """
MARCH_A, MARCH_B = "C5:1.5 Bb4:.5 Ab4:1 Eb4:1 | F4:3 -:1", "D5:1.5 C5:.5 Bb4:1 F4:1 | Eb4:3 -:1"
MARCH_CHORDS = "Eb | Ab | Bb | Eb | Eb/G | Gb | Ab | Bb | Eb | Ab | Bb | Eb | Eb/G | Gb | Bb | Eb"
RING_CHORDS = "Cm | Cm | Em | Em | Cm | Cm | Em | Em | Ab | Ab | E | E | Fm | Db | G | G"
DRIVE = [0, 0, 0, 1, 0, 0, 2, 1]


def stabs(prog, low, vel, rhythm):
    """Short brass chords on the given beats of each chord."""
    out = []
    for (at, dur, _), v in zip(prog, O.voicings(prog, low, low + 15, 3)):
        out += [O.Note(at + b, 0.3, p, vel * f) for b, f in rhythm if b < dur for p in v]
    return out


def score():
    start = O.changes("Cm | Cm | Ab | G | Cm | Cm | Db | G", START)
    orders = O.changes(ORDERS_CHORDS + " | " + ORDERS_CHORDS, ORDERS)
    reply = O.changes(REPLY_CHORDS + " | " + REPLY_CHORDS, REPLY)
    cello = O.changes(CELLO_CHORDS + " | " + CELLO_CHORDS, CELLOS)
    march, ring = O.changes(MARCH_CHORDS, MARCH), O.changes(RING_CHORDS, RING)
    build = O.changes("Cm | Cm | Ab | Ab | Fm | Db | G | G", BUILD)
    full = O.changes(ORDERS_CHORDS + " | " + REPLY_CHORDS, FULL)
    close = O.changes("Cm | Cm | Ab | G | Cm | Cm | Db | G", CLOSE)
    first, again = O.line(ORDERS_TUNE, ORDERS, 0.55), O.line(ORDERS_TUNE, ORDERS + 32, 0.66)
    ask, ask2 = O.line(REPLY_TUNE, REPLY, 0.62), O.line(REPLY_TUNE, REPLY + 32, 0.7)
    low = O.line(CELLO_TUNE, CELLOS, 0.6)
    solo = O.line(CELLO_TUNE, CELLOS + 32, 0.5)
    major = O.line(MARCH_TUNE + MARCH_A, MARCH, 0.68) + O.line(MARCH_TUNE + MARCH_B, MARCH + 32, 0.78)
    grand = O.line(ORDERS_TUNE, FULL, 0.8) + O.line(REPLY_TUNE, FULL + 32, 0.85)
    call = O.line("Eb5:1.5 F5:.5 G5:1 C5:1 | Ab5:2 G5:1 D5:1", 0, 0.5)  # the menu's call, gone minor
    far = O.line("-:4 | Eb4:2 C4:2 | E4:4 | -:4 | F4:2 Ab4:2 | F4:4 | G4:4 | -:4", RING + 32, 0.5)
    climb = O.ramp(O.line("C4:4 | D4:2 Eb4:2 | Eb4:4 | F4:2 Ab4:2 | Ab4:4 | Ab4:2 F4:2 | G4:4 | B4:4", BUILD, 0.65), 0.7, 1.1)
    drive, busy = lambda prog, v: O.pattern(prog, 36, DRIVE, 0.5, v), [0, 1, 2, 1]
    parts = [
        # tunes
        O.part("horn", first + again + ask2 + major + grand + climb, 4.5, 0.5, players=3, spread=0.18, pan=-0.25),
        O.part("horn", solo + far, 5, 0.7, players=1, pan=-0.2),
        O.part("trombone", O.shift(again, up=-12) + ask + O.shift(grand, up=-12), 2.5, 0.4, players=2, spread=0.2, pan=0.3),
        O.part("trumpet", major[len(major) // 2:] + grand, 2.5, 0.45, players=2, spread=0.2, pan=0.2),
        O.part("cellos", low + O.shift(solo, up=-12), 4, 0.45, players=2, spread=0.25, pan=0.3),
        O.part("clarinet", O.shift(ask, up=0), -2, 0.5, pan=0.1),
        O.part("glock", O.shift(call, RING) + O.shift(call, RING + 16), 2, 0.8, pan=0.35),
        # harmony, kept low and dark
        O.part("violas", O.pad(reply, 51, 65, 2, 0.4) + O.pad(cello, 51, 65, 3, 0.42) + O.pad(march, 51, 65, 3, 0.45)
               + O.pad(ring, 48, 63, 3, 0.42, 4) + O.pad(full, 51, 65, 3, 0.5), -5, 0.5, pan=0.15),
        O.part("trombone", O.pad(orders[8:], 46, 60, 3, 0.42) + O.pad(march, 46, 60, 3, 0.55) + O.pad(ring[8:], 43, 58, 3, 0.45, 6)
               + O.pad(build, 46, 60, 3, 0.52, 3), -4, 0.45, players=2, spread=0.2, pan=0.35),
        O.part("trombone_st", stabs(start[4:], 46, 0.45, ((0, 1), (1.5, .8))) + stabs(reply[8:], 46, 0.6, ((0, 1), (1.5, .8), (2, .9)))
               + stabs(full, 46, 0.72, ((0, 1), (1.5, .8), (2, .9))) + stabs(close[:4], 46, 0.45, ((0, 1), (1.5, .8))), 0, 0.45, pan=0.3),
        O.part("tuba", O.bass(orders[8:], 31, 0.45) + O.bass(march, 31, 0.6) + O.bass(ring, 31, 0.45) + O.bass(full, 31, 0.68), -2, 0.35, pan=0.15),
        O.part("basses", O.bass(orders, 31, 0.5) + O.bass(reply, 31, 0.52) + O.bass(cello, 31, 0.5) + O.bass(march, 31, 0.58)
               + O.bass(ring, 31, 0.5) + O.bass(build, 31, 0.55) + O.bass(full, 31, 0.65), -2, 0.3, players=2, spread=0.15, pan=0.4),
        # the engine room
        O.part("cellos_sp", drive(start, 0.55) + drive(orders, 0.55) + drive(reply, 0.6) + drive(cello[8:], 0.42) + drive(march, 0.6)
               + O.pattern(ring, 36, [0, None, 0, None, 0, None, 1, None], 0.5, 0.5) + O.ramp(drive(build, 0.6), 0.8, 1.1)
               + drive(full, 0.7) + O.ramp(drive(close, 0.58), 1.05, 0.95), 0, 0.3, players=2, spread=0.2, pan=0.3),
        O.part("basses_sp", O.pattern(start + orders, 36, [0, None, None, 0, None, None, 0, None], 0.5, 0.55)
               + O.pattern(reply + march + build + full + close, 36, [0, None, 0, 0], 0.5, 0.6), -2, 0.3, pan=0.4),
        O.part("violas_sp", O.pattern(start + orders[:8], 48, DRIVE, 0.5, 0.5) + O.pattern(cello[8:], 48, DRIVE, 0.5, 0.42)
               + O.pattern(ring, 48, DRIVE, 0.5, 0.45) + O.pattern(close, 48, DRIVE, 0.5, 0.52)
               + O.pattern(orders[8:], 48, busy, 0.25, 0.42) + O.pattern(reply, 48, busy, 0.25, 0.48) + O.pattern(march, 51, busy, 0.25, 0.5)
               + O.ramp(O.pattern(build, 48, busy, 0.25, 0.52), 0.7, 1.1) + O.pattern(full, 48, busy, 0.25, 0.58), 2, 0.35, pan=0.05),
        O.part("violins_sp", O.pattern(reply[8:], 55, [2, None, 1, 2, None, 1, 2, None], 0.5, 0.45) + O.pattern(march[8:], 58, [2, None, 1, 2, None, 1, 2, None], 0.5, 0.5)
               + O.pattern(full, 55, [2, None, 1, 2, None, 1, 2, None], 0.5, 0.58), 0, 0.35, pan=-0.35),
        # drums
        O.part("snare", M.snare(ORDERS + 32, 8, 0.4) + M.snare(REPLY, 16, 0.46) + M.snare(MARCH, 16, 0.56, True)
               + O.ramp(M.snare(BUILD, 8, 0.55, True), 0.55, 1.1) + M.snare(FULL, 16, 0.64, True) + M.snare(CLOSE, 4, 0.4), 4.5, 0.35, human=0.004, pan=0.1),
        O.part("tenor", M.hits([START + 4 * b + k for b in range(24) for k in (0, 1.5)], 0.5)
               + M.hits([RING + 4 * b + k for b in range(16) for k in (0, 3)], 0.45)
               + M.hits([at + 4 * b + k for at, n in ((REPLY, 16), (MARCH, 16), (BUILD, 8), (FULL, 16)) for b in range(n) for k in (0, 1.5, 2.5)], 0.6)
               + M.hits([CLOSE + 4 * b + k for b in range(8) for k in (0, 1.5)], 0.5), 1, 0.4, pan=-0.15),
        O.part("timpani", M.timpani(orders[8:], 0.45, ((0, 1), (3, .6))) + M.timpani(march, 0.6) + M.timpani(build, 0.55) + M.timpani(full, 0.7), 1.5, 0.45, pan=0.2),
        O.part("bassdrum", M.hits([ORDERS, REPLY, MARCH, MARCH + 32, RING, RING + 32, FULL, FULL + 32, CLOSE], 0.65), 0, 0.4),
        O.part("gong", M.hits([RING, RING + 32], 0.45), -8, 0.6),
        O.part("crash", M.hits([MARCH, FULL], 0.7), -9, 0.5, pan=-0.2),
        O.part("swell", [O.Note(FULL - 11.4, 11.5, 60, 1.0)], -14, 0.5, pan=0.2),
    ]
    return parts


def score_quiet():
    """The same bars with the power out."""
    prog = {
        START: "Cm | Cm | Ab | G | Cm | Cm | Db | G", ORDERS: ORDERS_CHORDS + " | " + ORDERS_CHORDS,
        REPLY: REPLY_CHORDS + " | " + REPLY_CHORDS, CELLOS: CELLO_CHORDS + " | " + CELLO_CHORDS, MARCH: MARCH_CHORDS,
        RING: RING_CHORDS, BUILD: "Cm | Cm | Ab | Ab | Fm | Db | G | G", FULL: ORDERS_CHORDS + " | " + REPLY_CHORDS,
        CLOSE: "Cm | Cm | Ab | G | Cm | Cm | Db | G"}
    whole = [c for at, names in prog.items() for c in O.changes(names, at)]
    pulse = [0, None, None, 0, None, None, 1, None]
    horn = (O.line(ORDERS_TUNE, ORDERS + 32, 0.42) + O.line(MARCH_TUNE + MARCH_A, MARCH, 0.45) + O.line(ORDERS_TUNE, FULL, 0.45)
            + O.line("-:4 | Eb4:2 C4:2 | E4:4 | -:4 | F4:2 Ab4:2 | F4:4 | G4:4 | -:4", RING + 32, 0.4))
    reed = O.line(ORDERS_TUNE, ORDERS, 0.4) + O.line(REPLY_TUNE, REPLY + 32, 0.42) + O.line(MARCH_TUNE + MARCH_B, MARCH + 32, 0.42)
    low = O.line(REPLY_TUNE, REPLY, 0.45, up=-12) + O.line(CELLO_TUNE, CELLOS, 0.48) + O.line(REPLY_TUNE, FULL + 32, 0.48, up=-12)
    call = O.line("Eb5:1.5 F5:.5 G5:1 C5:1 | Ab5:2 G5:1 D5:1", 0, 0.42)
    return [
        O.part("horn", horn, 4.5, 0.75, players=1, pan=-0.2),
        O.part("clarinet", reed, 4.5, 0.65, pan=0.15),
        O.part("cellos", low, 4.5, 0.55, pan=0.3),
        O.part("glock", O.shift(call, RING) + O.shift(call, RING + 16), 0, 0.85, pan=0.35),
        O.part("violas", O.pad(whole, 48, 63, 3, 0.32), -7, 0.6, pan=0.1),
        O.part("basses", O.bass(whole, 31, 0.42), -2, 0.4, pan=0.4),
        O.part("cellos_sp", O.pattern(whole, 36, pulse, 0.5, 0.34), 0, 0.45, pan=0.3),
        O.part("violas_sp", O.pattern(whole, 48, pulse, 0.5, 0.3), -1, 0.5, pan=0.05),
        O.part("timpani", M.timpani(whole[1::2], 0.26, ((0, 1),)), -1, 0.6, pan=0.2),
        O.part("tenor", M.hits([8 * b + k for b in range(BARS // 2) for k in (0, 1.5)], 0.3), -3, 0.6, pan=-0.15),
    ]


def main():
    music = os.path.join(os.path.dirname(__file__), "../../audio/music")
    outs = sys.argv[1:3] if len(sys.argv) > 2 else [os.path.join(music, "game_theme_1.ogg"), os.path.join(music, "game_theme_quiet_1.ogg")]
    for out, parts, loudness in ((outs[0], score(), -18.0), (outs[1], score_quiet(), -21.5)):
        audio, start = O.perform(parts, BPM, BARS * 4, 12, loudness)
        O.save_loop(audio, out)
        print("%s  %.1f s, loops from %.4f s, %.1f LUFS, peak %.1f dB" % ((out, audio.shape[1] / O.SR, start) + O.lufs(out)))


if __name__ == "__main__":
    main()
