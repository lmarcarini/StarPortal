"""The main menu's theme: "Eighth Seal", a slow march in D major for full orchestra.

    VSCO_DIR=/path/to/vsco-2-ce python3 tools/music/menu_theme.py [out.ogg]

The tune is an address. Seven notes ask (F# G A D, B A E), as seven glyphs are dialed, and an
eighth, the home note D, answers; the theme keeps the answer back until its last bar. A lone horn
calls it, the brass take it up over field drums, the strings sing the middle, and the whole
orchestra plays it once more a third higher, in F.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import orchestra as O  # noqa: E402

BPM = 84
BARS = 58
TUNES = 9  # the first parts of the score carry the tunes, the rest accompany
INTRO, FIRST, SECOND, SONG, CLIMB, GRAND, CODA = (4 * b for b in (0, 8, 16, 24, 32, 40, 48))

# ---------------------------------------------------------------- the material
CALL = "F#4:1.5 G4:.5 A4:1 D4:1 | B4:2 A4:1 E4:1"
THEME = CALL + """ | E4:1.5 F#4:.5 G4:1 C5:1 | B4:2 A4:2
 | F#4:1.5 G4:.5 A4:1 D5:1 | F5:2 D5:1 C5:1 | E5:1.5 D5:.5 C5:1 G4:1 | A4:4"""
THEME_HOME = THEME[: THEME.rindex("A4:4")] + "D5:4"
THEME_CHORDS = "D | G | C | Asus A | D | Bb | C | Dsus D"
SONG_TUNE = """D5:3 B4:1 | E5:3 C#5:1 | F#5:2 E5:1 C#5:1 | D5:3 F#4:1
 | B4:3 D5:1 | A5:2 F#5:1 D5:1 | G5:2 F#5:1 E5:1 | E5:2 D5:1 E5:1"""
SONG_CHORDS = "G | A/G | F#m7 | Bm | G | D/F# | Em7 | Asus A"
CLIMB_TUNE = """D5:3 B4:1 | E5:3 C#5:1 | F#5:2 E5:1 C#5:1 | D5:2 F#5:2
 | G5:3 F#5:1 | A5:3 D5:1 | Bb5:2 A5:1 G5:1 | G5:2 E5:2"""
CLIMB_CHORDS = "G | A/G | F#m7 | Bm | G | D/F# | Gm/Bb | Csus C"
HORN_ANSWER = """-:4 | -:1 A3:1 C#4:1 E4:1 | F#4:2 -:2 | -:1 F#3:1 B3:1 D4:1
 | D4:2 B3:2 | A3:1 D4:1 F#4:2 | G4:2 D4:2 | F4:2 E4:2"""


def snare(start, bars, vel, full=False):
    """A field drum: flams on the beat, a ruff into every fourth bar."""
    plain = [(0, 1), (1, .55), (1.5, .4), (1.75, .5), (2, .85), (3, .55), (3.25, .35), (3.5, .5), (3.75, .4)]
    busy = [(0, 1), (.5, .4), (.75, .5), (1, .7), (1.5, .4), (1.75, .5), (2, .9), (2.5, .4), (2.75, .5), (3, .7),
            (3.25, .4), (3.5, .55), (3.75, .5)]
    out = []
    for b in range(bars):
        for at, v in (busy if full else plain):
            if b % 4 == 3 and at >= 3:
                continue
            out.append(O.Note(start + 4 * b + at, 0.2, 60, vel * v))
            if at == 0:
                out.append(O.Note(start + 4 * b - 0.05, 0.1, 60, vel * 0.4))
        if b % 4 == 3:
            out += [O.Note(start + 4 * b + 3 + i / 8, 0.1, 60, vel * (0.35 + 0.06 * i)) for i in range(8)]
    return [n for n in out if n.at >= 0]


def hits(at, vel):
    return [O.Note(b, 1, 60, vel) for b in at]


def timpani(prog, vel, rhythm=((0, 1), (2.5, .5), (3, .7))):
    """The bass note of each bar on the drums, tuned into their range."""
    out = []
    for at, dur, name in prog:
        p = 41 + (O.chord(name)[0] - 41) % 12
        out += [O.Note(at + b, 1, p, vel * v) for b, v in rhythm if b < dur]
    return out


def score():
    c1, c2 = O.changes(THEME_CHORDS, FIRST), O.changes(THEME_CHORDS, SECOND)
    song, climb = O.changes(SONG_CHORDS, SONG), O.changes(CLIMB_CHORDS, CLIMB)
    grand = O.changes("F | Bb | Eb | Csus C | F | Db | Eb | Bb/F F", GRAND)
    intro = O.changes("Dsus2 | Dsus2 | D | G/D | D | C/D | D | Asus A", INTRO)
    coda = O.changes("Bb | C | D | G/D | D | G/D | Dsus2 | D | Dsus2 | Dsus2", CODA)
    tune1 = O.line(THEME, FIRST, 0.62)
    tune2 = O.line(THEME, SECOND, 0.78)
    tune3 = O.shift(O.line(THEME_HOME, GRAND, 0.95), up=3)
    sing = O.line(SONG_TUNE, SONG, 0.6)
    rise = O.ramp(O.line(CLIMB_TUNE, CLIMB, 0.85), 0.8, 1.05)
    answer = O.line(HORN_ANSWER, CLIMB, 0.72)
    last = O.line("F4:1.5 G4:.5 A4:1 D4:1 | G4:2 E4:2 | F#4:4 | -:4", CODA, 0.62)
    farewell = O.line("-:4 | -:4 | F#4:1.5 G4:.5 A4:1 D4:1 | B4:2 A4:1 E4:1 | D4:4", CODA + 8, 0.42)
    call = O.line("-:4 | -:4 | " + CALL + " | -:4 | -:4 | " + "F#4:1.5 G4:.5 A4:1 D5:1 | B4:2 A4:2", INTRO, 0.56)
    parts = [
        # tunes
        O.part("horn", O.shift(call, up=-12), 4.5, 0.7, players=1),
        O.part("horn", O.shift(tune1, up=-12) + O.shift(tune2, up=-12) + O.shift(tune3, up=-12) + answer
               + O.shift(last, up=-12), 4.5, 0.5, players=3, spread=0.18, pan=-0.3),
        O.part("horn", O.shift(farewell, up=-12), 4.5, 0.75, players=1, pan=-0.2),
        O.part("trumpet", tune2 + tune3, 3.5, 0.45, players=2, spread=0.2, pan=0.25),
        O.part("violins", O.shift(tune3, up=12) + sing + O.shift(rise, up=0), 4, 0.45, players=2, spread=0.35, pan=-0.35),
        O.part("violins", O.shift(rise, up=12), -4, 0.5, players=1, pan=-0.45),
        O.part("violas", O.shift(sing, up=-12) + O.shift(tune3, up=0), 0, 0.4, players=2, spread=0.3, pan=0.15),
        O.part("cellos", O.shift(sing, up=-12), 0, 0.4, players=1, pan=0.3),
        O.part("flute", O.shift(O.line("-:4 | -:4 | -:4 | -:4 | " + "A4:1 D5:1 F#5:2 | E5:4 | D5:2 F#5:2 | E5:2 C#5:2", INTRO, 0.45))
               + O.shift(tune3, up=12) + O.line("-:4 | -:4 | -:4 | -:4 | A4:2 D5:2 | B4:2 D5:2 | A4:4", CODA, 0.4), 0, 0.6, pan=-0.1),
        O.part("oboe", O.shift(sing, up=0)[8:] + tune3, -2.5, 0.5, pan=0.1),
        # harmony
        O.part("violas", O.pad(intro, 55, 69, 3, 0.42) + O.pad(c1, 55, 69, 3, 0.5) + O.pad(coda, 55, 69, 3, 0.45), -4.5, 0.5,
               players=1, pan=0.2),
        O.part("violins", O.pad(c1, 67, 79, 2, 0.42) + O.pad(c2, 67, 81, 3, 0.62) + O.pad(coda, 66, 79, 3, 0.42), -5, 0.5,
               players=1, pan=-0.4),
        O.part("cellos", O.pad(intro, 43, 57, 2, 0.45) + O.pad(c2, 48, 62, 3, 0.6) + O.pad(climb, 48, 62, 3, 0.62)
               + O.pad(grand, 48, 62, 3, 0.8) + O.pad(coda, 45, 59, 2, 0.45), -4.5, 0.45, pan=0.35),
        O.part("horn", O.pad(song, 53, 67, 3, 0.36), -5, 0.6, players=1, pan=-0.35),
        O.part("trombone", O.pad(c2, 48, 62, 3, 0.56) + O.pad(climb[4:], 48, 62, 3, 0.6, 3) + O.pad(grand, 48, 63, 3, 0.86)
               + O.pad(coda[:2], 48, 62, 3, 0.5), -3.5, 0.45, players=2, spread=0.2, pan=0.35),
        O.part("tuba", O.bass(c2, 33, 0.55) + O.bass(climb[4:], 33, 0.6) + O.bass(grand, 33, 0.85) + O.bass(coda[:2], 33, 0.5),
               -2, 0.35, pan=0.15),
        O.part("basses", O.bass(intro, 33, 0.5) + O.bass(c1, 33, 0.55) + O.bass(c2, 33, 0.65) + O.bass(song, 33, 0.5)
               + O.bass(climb, 33, 0.65) + O.bass(grand, 33, 0.85) + O.bass(coda, 33, 0.5), -2, 0.3, players=2, spread=0.15, pan=0.4),
        O.part("harp", O.pattern(song, 50, [0, 1, 2, 3, 4, 5, 4, 3], 0.5, 0.55) + O.pattern(intro[2:], 50, [0, 2, 3, 4, None, None, None, None], 0.5, 0.45)
               + O.pattern(climb[:6], 50, [0, 1, 2, 3, 4, 5, 6, 5], 0.5, 0.6) + O.pattern(coda[2:], 50, [0, 2, 3, 4, 5, None, None, None], 0.5, 0.45),
               -4, 0.5, pan=-0.55),
        # motion
        O.part("cellos_sp", O.ramp(O.pattern(intro[4:], 50, [0, 0, 1, 0, 2, 0, 1, 0], 0.5, 0.5), 0.6, 1)
               + O.pattern(c1, 45, [0, 0, 1, 0, 2, 0, 1, 0], 0.5, 0.5) + O.pattern(c2, 45, [0, 0, 1, 0, 2, 0, 1, 0], 0.5, 0.65)
               + O.pattern(climb, 45, [0, 0, 1, 0, 2, 0, 1, 0], 0.5, 0.6) + O.pattern(grand, 45, [0, 0, 1, 0, 2, 0, 1, 0], 0.5, 0.8),
               -1, 0.35, pan=0.35),
        O.part("violas_sp", O.pattern(c2, 57, [0, 2, 1, 2] * 2, 0.25, 0.5, per=4)
               + O.ramp(O.pattern(climb, 57, [0, 2, 1, 2] * 2, 0.25, 0.55, per=4), 0.7, 1.1) + O.pattern(grand, 57, [0, 2, 1, 2] * 2, 0.25, 0.7, per=4),
               -3, 0.35, players=1, pan=0.1),
        O.part("violins_sp", O.ramp(O.pattern(climb[4:], 69, [2, 1, 0, 1], 0.25, 0.55, per=4), 0.7, 1.1), -4, 0.4, pan=-0.35),
        O.part("trumpet_st", O.line("-:4 | -:4 | -:4 | -:2 A4:.5 A4:.25 A4:.25 A4:1 | -:4 | -:4 | -:4 | -:2 A4:.5 A4:.25 A4:.25 A4:1", SECOND, 0.7)
               + O.line("-:4 | -:4 | -:4 | -:2 C5:.5 C5:.25 C5:.25 C5:1 | -:4 | -:4 | -:4 | -:2 F5:.5 F5:.25 F5:.25 F5:1", GRAND, 0.8), -4, 0.45,
               players=2, spread=0.2, pan=0.3),
        # drums
        O.part("snare", snare(FIRST, 8, 0.42) + snare(SECOND, 8, 0.62, True) + O.ramp(snare(CLIMB + 16, 4, 0.6, True), 0.6, 1.1)
               + snare(GRAND, 8, 0.8, True) + O.ramp(snare(CODA, 2, 0.5), 1, 0.6), 4.5, 0.35, human=0.004, pan=0.1),
        O.part("tenor", hits([SECOND + 4 * b + k for b in range(8) for k in (0, 2.5)] + [GRAND + 4 * b + k for b in range(8) for k in (0, 1.5, 2.5)], 0.7),
               1, 0.4, pan=-0.15),
        O.part("timpani", timpani(c2, 0.62) + timpani(climb[4:], 0.6) + timpani(grand, 0.9) + timpani(coda[:3], 0.5, ((0, 1),)), 3, 0.45, pan=0.2),
        O.part("bassdrum", hits([SECOND, SECOND + 16, CLIMB, GRAND, GRAND + 8, GRAND + 16, GRAND + 24, CODA, CODA + 8], 0.8), 2, 0.4),
        O.part("crash", hits([SECOND, GRAND, GRAND + 16], 0.9), -6, 0.5, pan=-0.2),
        O.part("ting", hits([SONG, CLIMB, CODA + 8], 0.5), -9, 0.5, pan=0.3),
        O.part("swell", [O.Note(GRAND - 9.6, 10, 60, 1.0)], -10, 0.5, pan=0.2),
        O.part("glock", O.line("-:4 | -:4 | F#5:1.5 G5:.5 A5:1 D5:1 | B5:2 A5:1 E5:1 | D5:4", CODA + 16, 0.5), -4, 0.7, pan=0.4),
    ]
    return parts


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "../../audio/music/menu_theme_1.ogg")
    audio, start = O.perform(score(), BPM, BARS * 4, 12, -16.0)
    O.save_loop(audio, out)
    print("%s  %.1f s, loops from %.4f s, %.1f LUFS, peak %.1f dB" % ((out, audio.shape[1] / O.SR, start) + O.lufs(out)))


if __name__ == "__main__":
    main()
