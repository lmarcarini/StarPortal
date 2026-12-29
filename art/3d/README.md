# 3D assets

All CC0 (public domain), by Quaternius (https://quaternius.com), supplied by the owner on
2026-11-16. Textures were downscaled to at most 1024 px; models are unchanged.

- `megakit/`: Modular Sci-Fi MegaKit (Standard): walls, platforms, columns, decals and
  props; aliens left out. Flattened so each glTF finds its textures beside it.
- `essentials/`: a subset of the Sci-Fi Essentials Kit (Standard): crates, desks, chairs,
  lockers, shelves, barrels, a mug and a satellite dish.

No characters are included in these packs.

`textures/`: CC0 PBR sets from ambientCG for the Gate hall (see its README.txt).

Drone sets (supplied by the owner on 2026-12-16), CC0 by Quaternius; only the pieces the sets
use, textures downscaled to 1024 px:

- `nature/`: a subset of the Stylized Nature MegaKit (Standard): common, pine, twisted and dead
  trees, a bush, grass, a fern, plants, rocks and two mushrooms. The animal kit was left out on
  purpose, so the worlds do not look too much like Earth.
- `village/`: a subset of the Medieval Village MegaKit (Standard): brick and plaster wall panels,
  an arch, a corner, loose bricks, a chimney and a tiled roof, with the kit's Godot normal maps.

`gate/`: the Ring (the gate), made for this game in Blender by `tools/gate/build_ring_gate.py`
(2026-12-16). `ring_gate.glb` is what the game loads; `source/ring_gate.blend` is the editable
file (Godot skips that folder). Run the script again with Blender, or with Python and the `bpy`
module, after changing it; the game swaps the model's materials for its own by name. The Rings on
other worlds (the Drone's pictures) are the same model.

`gate/drone_station.glb`: the Drone's launch station in the Gate hall, made for this game in
Blender by `tools/gate/build_drone_station.py` (2026-12-22), with its editable file in `source/`.
It works the same way as the Ring's.

`artefacts/`: the artefacts' models, made for this game in Blender. `spine.glb` (2026-12-22) is
built by `tools/artefacts/build_spine.py`; `source/spine.blend` is the editable file.
`hover_pallet.glb`, which carries them, is built by `build_hover_pallet.py` the same way.

`office/`: the director's desk in the Office and everything on it, made for this game in Blender by
`tools/office/build_office_desk.py` (2026-12-28), with its editable file in `source/`. The script also
bakes `desk_shade.png`, the soft shadows on the desk; `star_globe.png` is painted by
`tools/office/paint_star_globe.py`. The words, photographs and cards are laid on it by the game.

`people/`: the 3D staff of the trial of 2026-12-28 (F6 swaps them for the drawn staff), built by
`tools/people/build_people.py`: `person_female.glb` and `person_male.glb` hold the bodies, clothes,
hair and movements in pieces, and the `*.png` are their paint; the game puts a person together from
their appearance record (`src/ui/portrait/body3d/`). `person_*.glb` is for the Gate hall (about
8,800 triangles a person), `person_*_far.glb` for the base's cut-away (about 3,100, in one draw) and
`person_*_near.glb`, head and chest only, for the large portraits. The bodies start from MakeHuman's base mesh and
shape targets (https://github.com/makehumancommunity/makehuman, CC0); the rest is made here. Hair is a cap with
chunky locks or curls over it (`tools/people/locks.py`). In the game each head goes part of the
way to the proportions of the same person's drawn head (`person_face.gd`), and the large portraits use the drawn
portraits' colours under a soft lamp (`person_studio_look.gd`, `studio_*.gdshader`); `marks.png` holds the folds, the
tired eyes and the scar, and `details.png` the badges, stripe, stethoscope and the like that the
portraits wear (`person_details.gd`, painted by `tools/people/details.py`). Women have a face shape of their own
(`HERS` in `tools/people/base.py`), and `person_collar.gd` fits the neck and the collar to each other.
Under the eyes every face follows one even outline (`HERS` and `HIS` in `person_face.gd`), after the owner's reference
picture. The portraits' straight hair is sheets of combed clumps from a parting or toward a tie
(`tools/people/combed.py`), and their collars, lapels and ties are painted by `tools/people/fronts.py` (`front_*.png`).
