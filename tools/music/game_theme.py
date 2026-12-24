"""The music under play: "The Long Watch", five quiet minutes in E minor and G major.

    VSCO_DIR=/path/to/vsco-2-ce python3 tools/music/game_theme.py [out.ogg]

Written to be worked under for hours: thin, unhurried, with rests, and no drums for most of it.
Harp and clarinet open; a horn gives the watch its own tune; the strings answer it as a hymn; a
light march for woodwinds and field drum passes through; then the Ring's own hour, two chords
that do not belong together, with the menu theme's seven-note call far off on bells.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import menu_theme as M  # noqa: E402
import orchestra as O  # noqa: E402

BPM = 76
BARS = 92
TUNES = 9  # the first parts of the score carry the tunes, the rest accompany
DAWN, WATCH, HYMN, MARCH, RING, HOME = (4 * b for b in (0, 16, 34, 50, 68, 84))

DAWN_CHORDS = "Em9 | Cmaj7 | G | Dsus | Em9 | Cmaj7 | Am7 | Dsus D"
REED = """-:4 | -:1 B4:1 E5:1 D5:1 | B4:3 A4:1 | G4:2 A4:2 | -:4 | -:1 E5:1 G5:1 F#5:1 | E5:2 C5:2 | D5:4
 | -:4 | -:4 | -:1 D5:1 B4:1 G4:1 | A4:4 | -:4 | -:1 G4:1 B4:1 E5:1 | C5:2 B4:1 A4:1 | A4:4"""
WATCH_TUNE = """B3:2 E4:2 | G4:3 F#4:1 | D4:3 B3:1 | A3:4 | B3:2 E4:2 | G4:2 A4:2 | C5:3 B4:1 | A4:4"""
WATCH_CHORDS = "Em | C | G | D/F# | Em | C | Am7 | Dsus D"
ANSWER = """G4:2 C5:2 | B4:1 A4:3 | D5:2 B4:2 | G4:4 | E5:3 D5:1 | B4:3 G4:1 | C5:2 B4:1 A4:1 | A4:2 B4:2 | G4:4 | -:4"""
ANSWER_CHORDS = "C | D | G/B | Em | C | G/B | Am7 | Dsus D | G | Gsus2"
HYMN_TUNE = """D5:3 E5:1 | F#5:2 D5:2 | G5:3 F#5:1 | E5:4 | C5:2 E5:2 | D5:3 B4:1 | A4:2 C5:2 | B4:2 A4:2
 | D5:3 E5:1 | F#5:2 A5:2 | B5:3 A5:1 | G5:4 | E5:2 G5:2 | D5:3 B4:1 | C5:1 B4:1 A4:2 | G4:4"""
HYMN_CHORDS = "G | D/F# | Em | C | Am7 | G/B | C | D | G | D/F# | Em | C | Am7 | G/D | Dsus D | G"
MARCH_TUNE = """A4:1.5 B4:.5 D5:1 E5:1 | F#5:3 E5:1 | D5:1.5 C#5:.5 B4:2 | A4:4
 | B4:1.5 C#5:.5 D5:1 F#5:1 | E5:2 D5:2 | C#5:1.5 D5:.5 E5:2 | E5:3 -:1"""
MARCH_HOME = MARCH_TUNE[: MARCH_TUNE.rindex("C#5:1.5")] + "D5:1.5 E5:.5 F#5:1 E5:1 | D5:3 -:1"
MARCH_CHORDS = "D | D/F# | G | D | Bm | G | A | Asus A"
MARCH_CHORDS_HOME = "D | D/F# | G | D | Bm | G | A | D"
RING_CHORDS = "Em7 | Em7 | Ebmaj7 | Ebmaj7 | Em7 | Em7 | Ebmaj7 | Ebmaj7 | Cmaj7 | Cmaj7 | Bm7 | Bm7 | Cmaj7 | Cmaj7 | Dsus | Dsus"


def far_drum(start, bars, vel):
    """A field drum with the snares slack, across the yard: it marks time and leaves room."""
    out = []
    for b in range(bars):
        steps = [(0, 1), (1.5, .45), (1.75, .55), (2, .8), (3, .5)] if b % 2 == 0 else [(0, .9), (1, .5), (2, .8), (2.5, .4), (2.75, .5), (3, .6)]
        out += [O.Note(start + 4 * b + at, 0.2, 60, vel * v) for at, v in steps]
        if b % 8 == 7:
            out += [O.Note(start + 4 * b + 3 + i / 8, 0.1, 60, vel * (0.25 + 0.05 * i)) for i in range(1, 8)]
    return out


def score():
    dawn = O.changes(DAWN_CHORDS + " | " + DAWN_CHORDS, DAWN)
    watch, answer = O.changes(WATCH_CHORDS, WATCH), O.changes(ANSWER_CHORDS, WATCH + 32)
    hymn = O.changes(HYMN_CHORDS, HYMN)
    march = O.changes(MARCH_CHORDS + " | " + MARCH_CHORDS_HOME, MARCH)
    turn = O.changes("Dsus2 | Dsus2", MARCH + 64)
    ring = O.changes(RING_CHORDS, RING)
    home = O.changes("Em9 | Cmaj7 | G | Dsus | Em9 | Cmaj7 | Am7 | Dsus", HOME)
    reed = O.line(REED, DAWN, 0.5)
    tune = O.line(WATCH_TUNE, WATCH, 0.55)
    reply = O.line(ANSWER, WATCH + 32, 0.5)
    hymnal = O.ramp(O.line(HYMN_TUNE, HYMN, 0.62), 0.8, 1.05)
    first, second = O.line(MARCH_TUNE, MARCH, 0.55), O.line(MARCH_HOME, MARCH + 32, 0.66)
    call = O.line("G4:1.5 A4:.5 B4:1 E4:1 | C5:2 B4:1 F#4:1", 0, 0.5)  # the menu's call, gone minor
    parts = [
        # tunes
        O.part("clarinet", reed + O.line("-:4 | -:1 B4:1 E5:1 D5:1 | B4:4 | -:4 | -:4 | -:1 E5:1 G5:1 E5:1 | E5:2 C5:2 | A4:4", HOME, 0.42),
               5, 0.6, pan=0.15),
        O.part("horn", tune + O.shift(second, up=-12), 3.5, 0.6, players=2, spread=0.15, pan=-0.25),
        O.part("violins", reply + hymnal, 4, 0.5, players=2, spread=0.35, pan=-0.35),
        O.part("violas", O.shift(hymnal[16:], up=-12), -1, 0.45, pan=0.15),
        O.part("cellos", O.shift(reply, up=-12), -1, 0.45, pan=0.3),
        O.part("flute", first + O.shift(second, up=0), 1.5, 0.55, pan=-0.1),
        O.part("oboe", O.shift(first[9:], 0) + second, 0, 0.5, pan=0.1),
        O.part("glock", O.shift(call, RING + 16, up=12) + O.shift(call, RING + 48, up=12), 5, 0.85, pan=0.35),
        O.part("horn", O.shift(O.line("F#4:1.5 G4:.5 A4:1 D4:1 | B4:2 A4:2", 0, 0.4), RING + 40, up=-12), 3, 0.9, players=1, pan=-0.3),
        # harmony
        O.part("violas", O.pad(dawn, 55, 69, 3, 0.36) + O.pad(watch, 55, 69, 3, 0.38) + O.pad(answer, 55, 67, 2, 0.38)
               + O.pad(hymn[:8], 55, 69, 2, 0.45) + O.pad(march, 57, 69, 2, 0.4) + O.pad(turn, 55, 69, 3, 0.35) + O.pad(home, 55, 69, 3, 0.34),
               -4, 0.55, pan=0.25),
        O.part("violins", O.pad(dawn[9:], 69, 81, 2, 0.32) + O.pad(watch, 67, 79, 2, 0.32) + O.pad(ring, 71, 86, 3, 0.2) + O.pad(home, 67, 81, 2, 0.32),
               -5, 0.65, pan=-0.4),
        O.part("cellos", O.pad(dawn, 40, 55, 2, 0.4) + O.pad(watch, 40, 55, 2, 0.42) + O.pad(hymn, 45, 59, 2, 0.48)
               + O.pad(march[8:], 45, 59, 2, 0.45) + O.pad(turn, 45, 59, 2, 0.36) + O.pad(ring, 40, 55, 2, 0.36) + O.pad(home, 40, 55, 2, 0.38),
               -4, 0.5, pan=0.35),
        O.part("basses", O.bass(watch, 33, 0.45) + O.bass(answer, 33, 0.42) + O.bass(hymn, 33, 0.5) + O.bass(march, 33, 0.48)
               + O.bass(ring, 28, 0.42), -2, 0.4, players=2, spread=0.15, pan=0.4),
        O.part("horn", O.pad(hymn[8:], 53, 67, 3, 0.4), -4, 0.65, pan=-0.35),
        O.part("trombone", O.pad(hymn[8:], 48, 62, 2, 0.4) + O.pad(march[8:], 48, 62, 3, 0.42), -5, 0.55, players=2, spread=0.2, pan=0.35),
        O.part("harp", O.pattern(dawn, 52, [0, 2, 3, 4, None, 3, 2, None], 0.5, 0.5)
               + O.pattern(answer, 50, [0, 1, 2, 3, 4, 3, 2, 1], 0.5, 0.42) + O.pattern(hymn[8:], 50, [0, 1, 2, 3, 4, 5, 4, 3], 0.5, 0.45)
               + O.pattern(ring, 64, [0, None, None, 2, None, None, 3, None], 0.5, 0.4)
               + O.pattern(home, 52, [0, 2, 3, 4, None, None, None, None], 0.5, 0.42), -2, 0.6, pan=-0.5),
        # motion
        O.part("cellos_sp", O.ramp(O.pattern(watch, 40, [0, None, 1, None, 2, None, 1, None], 0.5, 0.42), 0.7, 1)
               + O.pattern(march, 45, [0, None, 1, 0, 2, None, 1, None], 0.5, 0.48), -3, 0.45, pan=0.35),
        O.part("violas_sp", O.pattern(march[8:], 57, [0, 1, 2, 1], 0.5, 0.42), -4, 0.45, pan=0.1),
        # drums
        O.part("snare", far_drum(MARCH, 16, 0.38), -1, 0.6, human=0.004, pan=0.2),
        O.part("timpani", M.timpani(hymn[8:], 0.36, ((0, 1),)) + M.timpani(march[8:], 0.42, ((0, 1), (2, .6))), 0, 0.55, pan=0.2),
        O.part("gong", M.hits([RING, RING + 32], 0.36), -9, 0.7),
        O.part("ting", M.hits([HYMN + 32, MARCH + 32], 0.4), -12, 0.6, pan=0.3),
    ]
    return parts


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "../../audio/music/game_theme_1.ogg")
    audio, start = O.perform(score(), BPM, BARS * 4, 12, -18.0)
    O.save_loop(audio, out)
    print("%s  %.1f s, loops from %.4f s, %.1f LUFS, peak %.1f dB" % ((out, audio.shape[1] / O.SR, start) + O.lufs(out)))


if __name__ == "__main__":
    main()
