# The opening video

`video/opening.ogv` (49 s, 1920 x 1080, 24 fps) plays on New game (`src/scenes/opening/`). It is made here from
the game's own Ring, glyphs and Gate hall. The words over it are not in the video: they are in
`src/scenes/opening/opening_cues.gd` and `localization/core.csv`.

| File | Does |
| --- | --- |
| `lib.py` | The parts of the mine in Blender: salt, the Ring under its crust, people, lamps, the render |
| `shots.py` | The five mine shots: tunnel, find, dig, marks, reveal |
| `hall_film.tscn` | Films today's shot in the game's Gate hall, from where the mine's last shot stood |
| `grade.py`, `film.py` | Haze, dust and film look; makes the frames between the rendered ones; the cut |
| `menu_still.py` | The main menu's first picture, `art/plates/ring_buried.jpg`: the Dig shot half done, with nobody there |
| `score.py` | All of the sound |
| `render.sh` | Runs everything, in order |

It needs Python with `bpy numpy scipy scikit-image opencv-python-headless OpenEXR pillow`, ffmpeg
with libtheora, Godot and an X display (`xvfb-run` will do). No graphics card is needed: the mine
takes about three hours on 4 cores. `render.sh` keeps finished pictures, so after a change to one shot delete only
that shot's pictures and run it again.

    GODOT_BIN=/path/to/godot PYTHON=/path/to/python tools/cutscene/render.sh /tmp/opening

The picture is stored with its shadows lifted, because Theora turns dark places to blocks, so it
looks pale in a video player; `src/scenes/opening/opening_film.gdshader` puts them back. `LIFT` in
`film.py` and in that shader must agree. `master` in `score.py` sets the loudness: compare it with
the game's own sounds after a change, above 400 Hz too, since small speakers play little below that.

The cut's times are in three places that must agree: `CUT` in `film.py`, the cues at the top of
`score.py`, and `opening_cues.gd`.
