"""The artefact screen's music: "Specimen", two and a half minutes that never settle.

    VSCO_DIR=/path/to/vsco-2-ce python3 tools/music/artefact_theme.py [out.ogg]

Alone with an object nobody here made. A low note that will not move, chords a tritone apart that
slide past each other, muted horn and bassoon from another room, and a voice of glass that tries
the menu theme's seven-note call, gets a note wrong each time, and is never answered. No beat to
follow, no drums but a far roll.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import orchestra as O  # noqa: E402

BPM = 54
BARS = 34
TUNES = 4  # the first parts of the score carry the tunes, the rest accompany

CHORDS = """Cm | Cm | F#m | F#m | Cm | Cm | Ebm | Ebm | Am | Am | F#m | F#m | Cm | Cm | Bm | Bm
 | Cm | Cm | Ebm | Ebm | F#m | F#m | Am | Am | Cm | Cm | Abm | Abm | Bm | Bm | Cm | Cm | Csus2 | Csus2"""


def score():
    prog = O.changes(CHORDS)
    # the call, wrong in a new place each time
    asks = [(2, "Eb5:1.5 F5:.5 G5:1 C5:1 | Ab5:2 F#5:2"), (8, "E5:1.5 F5:.5 A5:1 C5:1 | G#5:4"),
            (15, "F#5:1.5 G5:.5 B4:2 | F5:4"), (21, "C#5:1.5 D5:.5 F#5:1 A4:1 | G5:2 F5:2"), (27, "Eb5:1.5 E5:.5 G5:2 | D5:4")]
    glass = [n for bar, text in asks for n in O.line(text, 4 * bar, 0.5)]
    echo = [n._replace(at=n.at + 5.5, midi=n.midi - 12, vel=0.32) for n in glass[::2]]
    horn = [n for bar, text in ((5, "G4:3 F#4:1 | F#4:4"), (17, "Eb4:3 D4:1 | Bb3:4"), (25, "G4:2 Ab4:2 | Ab4:3 G4:1"))
            for n in O.line(text, 4 * bar, 0.4, swell=-6)]
    bassoon = [n for bar, text in ((11, "C#3:3 C3:1 | C3:4"), (22, "A2:2 C3:1 B2:1 | Eb3:4"), (30, "C3:3 Db3:1 | C3:4"))
               for n in O.line(text, 4 * bar, 0.42, swell=-5)]
    swells = [O.Note(4 * b, 7.5, p, 0.4, 14) for b, p in ((3, 54), (7, 51), (13, 48), (19, 51), (25, 48), (29, 47))]
    drone = [O.Note(4 * b, 9.5, 36, 0.42) for b in range(0, BARS, 2)]
    return [
        O.part("glass", glass + echo, 0, 0.8, players=1, pan=0.2, human=0.04),
        O.part("horn_mute", horn, 1, 0.9, pan=-0.4, human=0.03),
        O.part("bassoon", bassoon, 1, 0.8, pan=0.35, human=0.03),
        O.part("glock", [O.Note(n.at + 0.12, 1, n.midi, 0.2) for n in glass[1::3]], -8, 0.9, pan=-0.3),
        O.part("basses", drone, 0, 0.5, players=2, spread=0.3, pan=0.1),
        O.part("violas", O.pad(prog, 50, 64, 3, 0.26), -5, 0.7, players=2, spread=0.5),
        O.part("cellos_tr", swells, -3, 0.6, pan=0.35),
        O.part("violas_tr", O.shift(swells, 0.5, 6), -6, 0.7, pan=-0.35),
        O.part("gong", [O.Note(4 * b, 4, 60, v) for b, v in ((0, 0.3), (12, 0.4), (24, 0.35))], -5, 0.7),
        O.part("timpani_roll", [O.Note(4 * b, 6, 48, 0.55, 12) for b in (14, 28)], -9, 0.7, pan=-0.2),
        O.part("ting", [O.Note(4 * b + 2, 4, 60, 0.35) for b in (6, 16, 20, 31)], -10, 0.8, pan=0.4),
    ]


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "../../audio/music/artefact_theme_1.ogg")
    audio, start = O.perform(score(), BPM, BARS * 4, 8, -23.0)
    O.save_loop(audio, out)
    print("%s  %.1f s, loops from %.4f s, %.1f LUFS, peak %.1f dB" % ((out, audio.shape[1] / O.SR, start) + O.lufs(out)))


if __name__ == "__main__":
    main()
