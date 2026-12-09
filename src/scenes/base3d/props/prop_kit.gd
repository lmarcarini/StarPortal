class_name PropKit
extends RefCounted
## The props the dressing draws (M16-14): every Prop_* of the two kits in art/3d (by its file name
## in lower case, "prop_desk_medium"; the Sci-Fi Essentials win a clash) at the kit scale, tinted
## and matted by BaseKit, plus the generated pieces of PropGen. Meshes are made once per piece.
## Design: docs/content/base-3d.md section 3

const _DIRS: Array[String] = ["res://art/3d/essentials/", "res://art/3d/megakit/"]

## File names (without .gltf) of the props in each kit; listed, not scanned, so an exported game
## (which has no .gltf files to list) finds them too.
const _ESSENTIALS: Array[String] = [
	"Prop_Barrel1",
	"Prop_Barrel2_Closed",
	"Prop_Chair",
	"Prop_Crate",
	"Prop_Crate_Large",
	"Prop_Crate_Tarp",
	"Prop_Crate_Tarp_Large",
	"Prop_Desk_L",
	"Prop_Desk_Medium",
	"Prop_Desk_Small",
	"Prop_Locker",
	"Prop_Mug",
	"Prop_SatelliteDish",
	"Prop_Shelves_ThinTall",
	"Prop_Shelves_WideShort",
]
const _MEGAKIT: Array[String] = [
	"Prop_AccessPoint",
	"Prop_Barrel_Large",
	"Prop_Chest",
	"Prop_Computer",
	"Prop_Crate3",
	"Prop_Crate4",
	"Prop_Fan_Small",
	"Prop_ItemHolder",
	"Prop_Light_Corner",
	"Prop_Light_Floor",
	"Prop_Light_Small",
	"Prop_Light_Wide",
	"Prop_PipeHolder",
	"Prop_Vent_Big",
	"Prop_Vent_Small",
	"Prop_Vent_Wide",
]

var _kit: BaseKit = BaseKit.new()
var _meshes: Dictionary[StringName, Mesh] = {}
var _files: Dictionary[StringName, String] = {}


## True when [param piece] is a kit prop or a generated piece.
func has(piece: StringName) -> bool:
	_index()
	return _files.has(piece) or PropGen.NAMES.has(piece)


## The mesh of a piece, or null for an unknown name.
func mesh(piece: StringName) -> Mesh:
	if not has(piece):
		return null
	if not _meshes.has(piece):
		_meshes[piece] = (
			PropGen.make(piece) if PropGen.NAMES.has(piece) else _kit.prop_mesh(_files[piece])
		)
	return _meshes[piece]


## Bounds of a piece before the room's transform (metres), or an empty box.
func bounds(piece: StringName) -> AABB:
	var m: Mesh = mesh(piece)
	return m.get_aabb() if m != null else AABB()


## Every kit prop name.
func kit_pieces() -> Array[StringName]:
	_index()
	return _files.keys()


func _index() -> void:
	if not _files.is_empty():
		return
	for file: String in _ESSENTIALS:
		_files[StringName(file.to_lower())] = _DIRS[0] + file + ".gltf"
	for file: String in _MEGAKIT:
		var key := StringName(file.to_lower())
		if not _files.has(key):
			_files[key] = _DIRS[1] + file + ".gltf"
