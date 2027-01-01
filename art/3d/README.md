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

`people/`: the 3D staff, built by
`tools/people/build_people.py`: `person_female.glb` and `person_male.glb` hold the bodies, clothes,
hair and movements in pieces, and the `*.png` are their paint; the game puts a person together from
their appearance record (`src/ui/portrait/body3d/`). `person_*.glb` is for the Gate hall (about
8,200 triangles a person), `person_*_far.glb` for the base's cut-away (under 4,000, in one draw) and
`person_*_near.glb`, head and chest only, for the large portraits.

Sources, both CC0: the bodies start from MakeHuman's base mesh and shape targets
(https://github.com/makehumancommunity/makehuman), and the heads from the two stylised bodies of
Blender's Human Base Meshes 1.4.1 (address in `build_people.py`), read by
`sculpt.py`. The rest is made here:

- `faces.py`: the shapes a face is mixed from (age, width, cheeks, chin, eyes, nose, mouth).
  `PersonAncestry` mixes them into the faces of each people.
- `heads.py`: the head's pieces, each with the face's shapes; brows, lashes and collars are
  drawn in `trims.py`, beards grown in `beards.py`, and six frames of glasses and three eyepatches
  made in `wear.py`; the game picks one, and its colour, for each person (`person_wear.gd`).
- `hair.py`: the hairstyles, as combed sheets (`combed.py`), ringlets (`locks.py`) and tails.
- `masks.py`: the face's paint (`face_*_a/b/c/d.png`: lips, flush and lids; folds and beard;
  hairlines; the six scars of `scars.py`), the strands (`hair.png`) and the pores (`pores.png`).
- `garments.py`, `paint.py`, `movement.py`: the clothes, their paint and the walks.
- `field.py`: what a team does out on a world (guarding, photographing, typing on a laptop and ten
  more), baked by `build_field.py` into `field_female.glb` and `field_male.glb`: the skeleton and the
  movements, no body. It needs only numpy; run it again after the bodies change.
- `fronts.py`, `details.py`: collars, lapels and ties (`front_*.png`), and the badges, stripe,
  stethoscope and the like (`details.png`), that the portraits wear.

Skin and hair take their colour in the game (`person_face.gdshaderinc`, `person_hair.gdshader`), and
the large portraits add pores and strands under the studio's lamps (`studio_*.gdshader`).

`aliens/`: the other peoples in 3D, made for this game by `tools/aliens/build_aliens.py` (2026-12-31),
with nothing from outside. `ushen`, `oru` and `ossar` are whole figures; `kindred_female` and
`kindred_male` are only clothes, worn over the staff's bodies in `people/`. The three levels of detail
are named as the staff's. `grain_*.png` (bark, wet hide, dry hide, cloth, metal) are painted by
`tools/aliens/grain.py`. The colours are not in the models: the vertex colour says where each goes.
