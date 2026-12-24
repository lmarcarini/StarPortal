# The music

| File | Does |
| --- | --- |
| `orchestra.py` | The orchestra: written notes in, recorded instruments, one hall, a seamless loop out |
| `menu_theme.py` | "Eighth Seal", the main menu's theme, to `audio/music/menu_theme_1.ogg` |
| `game_theme.py` | "Standing Orders", the music under play, in full and toned down, to `audio/music/game_theme_1.ogg` and `game_theme_quiet_1.ogg` (played together by `game_theme.tres`) |
| `artefact_theme.py` | "Specimen", the artefact screen's music, to `audio/music/artefact_theme_1.ogg` |

The instruments are VSCO 2 Community Edition by Versilian Studios (public domain, CC0). They are
not in this repository (about 1 GB is used). To render, with numpy, scipy and ffmpeg:

    git clone --depth 1 https://github.com/sgossner/VSCO-2-CE ~/vsco-2-ce
    python3 tools/music/menu_theme.py
    python3 tools/music/game_theme.py
    python3 tools/music/artefact_theme.py

Each takes about a minute on 4 cores, and is seeded: the same score gives the same performance.
`VSCO_DIR` names another folder for the samples.

To change a piece, edit its script. Tunes are text (`F#4:1.5` is a note and its beats, `|` a bar
line that is checked), chords are names, and `score()` lists every part with its gain in dB.
The script prints the loop start: it must match `loop_offset` in the file's `.import`. The game counts bars
to change version on the beat: a new tempo for `game_theme.py` also needs `BAR_S` in
`music_driver.gd`.
