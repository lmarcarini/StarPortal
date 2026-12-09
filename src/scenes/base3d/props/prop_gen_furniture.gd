class_name PropGenFurniture
extends RefCounted
## The furniture of the living and working rooms (M16-15), each made of a few matte boxes in the
## kit's blunt style: a bunk bed, a medical bed with its side screen and drip stand, a filing
## cabinet, a notice board, a kit rack and a bench. Real sizes in metres (the dressing's scale is
## 1), standing on y = 0 with their middle on the origin and their front towards south (+z).
## Design: docs/content/base-3d.md section 3

const BUNK: StringName = &"gen_bunk"
const MEDBED: StringName = &"gen_medbed"
const CABINET: StringName = &"gen_cabinet"
const NOTICEBOARD: StringName = &"gen_noticeboard"
const KITRACK: StringName = &"gen_kitrack"
const BENCH: StringName = &"gen_bench"

## Every furniture piece name.
const NAMES: Array[StringName] = [BUNK, MEDBED, CABINET, NOTICEBOARD, KITRACK, BENCH]

const _FRAME: Color = Color(0.2, 0.21, 0.23)
const _MATTRESS: Color = Color(0.3, 0.34, 0.4)
const _BLANKET: Color = Color(0.25, 0.29, 0.2)
const _SHEET: Color = Color(0.62, 0.65, 0.66)
const _PANEL: Color = Color(0.5, 0.58, 0.58)
const _CORK: Color = Color(0.42, 0.32, 0.2)
const _PAPER: Color = Color(0.68, 0.66, 0.6)
const _PACK: Color = Color(0.27, 0.3, 0.22)
const _HELMET: Color = Color(0.17, 0.19, 0.2)
const _WOOD: Color = Color(0.36, 0.3, 0.24)
const _STEEL: Color = Color(0.4, 0.42, 0.44)


## The mesh of a furniture piece, or null for another name.
static func make(piece: StringName) -> Mesh:
	var parts: Array = []
	match piece:
		BUNK:
			parts = _bunk()
		MEDBED:
			parts = _medbed()
		CABINET:
			parts = _cabinet()
		NOTICEBOARD:
			parts = _noticeboard()
		KITRACK:
			parts = _kitrack()
		BENCH:
			parts = _bench()
		_:
			return null
	return _build(parts)


## One part: a box of [param size] centred at [param centre] (y is the middle) in [param color].
static func _p(centre: Vector3, size: Vector3, color: Color) -> Array:
	return [centre, size, color]


## A box whose bottom is at [param y0] and whose footprint is centred at (x, z).
static func _b(x: float, y0: float, z: float, size: Vector3, color: Color) -> Array:
	return _p(Vector3(x, y0 + size.y * 0.5, z), size, color)


static func _build(parts: Array) -> Mesh:
	var by_color: Dictionary[Color, SurfaceTool] = {}
	for part: Array in parts:
		var color: Color = part[2]
		if not by_color.has(color):
			var fresh := SurfaceTool.new()
			fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
			by_color[color] = fresh
		var box := BoxMesh.new()
		box.size = part[1]
		var centre: Vector3 = part[0]
		by_color[color].append_from(box, 0, Transform3D(Basis.IDENTITY, centre))
	var out := ArrayMesh.new()
	for color: Color in by_color:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.9
		mat.metallic = 0.05
		var tool: SurfaceTool = by_color[color]
		tool.set_material(mat)
		tool.commit(out)
	return out


## A bunk bed 2.0 x 1.0 m, 1.7 m high: four posts, two mattresses with blankets, a ladder at the
## east end.
static func _bunk() -> Array:
	var out: Array = []
	for x: float in [-0.97, 0.97]:
		for z: float in [-0.45, 0.45]:
			out.append(_b(x, 0.0, z, Vector3(0.07, 1.7, 0.07), _FRAME))
	for y: float in [0.3, 0.95]:
		out.append(_b(0.0, y, 0.0, Vector3(1.98, 0.06, 0.94), _FRAME))
		out.append(_b(-0.05, y + 0.06, 0.0, Vector3(1.8, 0.14, 0.84), _MATTRESS))
		out.append(_b(0.35, y + 0.2, 0.0, Vector3(1.2, 0.04, 0.8), _BLANKET))
	out.append(_b(-0.85, 0.2, 0.0, Vector3(0.28, 0.06, 0.4), _SHEET))
	out.append(_b(-0.85, 0.85, 0.0, Vector3(0.28, 0.06, 0.4), _SHEET))
	out.append(_b(1.04, 0.0, -0.2, Vector3(0.04, 1.35, 0.05), _STEEL))
	out.append(_b(1.04, 0.0, 0.2, Vector3(0.04, 1.35, 0.05), _STEEL))
	for y: float in [0.3, 0.6, 0.9, 1.2]:
		out.append(_b(1.04, y, 0.0, Vector3(0.04, 0.04, 0.4), _STEEL))
	return out


## A medical bed 2.0 x 0.9 m with a side screen frame along its north side and a drip stand at
## the head (east end); the piece is 2.3 m wide and 1.2 m deep, the bed on its south half.
static func _medbed() -> Array:
	var out: Array = []
	out.append(_b(-0.15, 0.1, 0.3, Vector3(2.0, 0.3, 0.9), _FRAME))
	out.append(_b(-0.15, 0.4, 0.3, Vector3(1.96, 0.14, 0.86), _SHEET))
	out.append(_b(0.65, 0.54, 0.3, Vector3(0.5, 0.08, 0.5), _SHEET))
	out.append(_b(-0.55, 0.54, 0.3, Vector3(0.9, 0.04, 0.8), _MATTRESS))
	for x: float in [-1.0, 0.7]:
		for z: float in [-0.1, 0.7]:
			out.append(_b(x, 0.0, z, Vector3(0.07, 0.12, 0.07), _STEEL))
	out.append(_b(-0.15, 0.0, -0.5, Vector3(2.2, 0.05, 0.08), _FRAME))
	out.append(_b(-0.15, 1.45, -0.5, Vector3(2.2, 0.05, 0.05), _FRAME))
	for x: float in [-1.25, 0.95]:
		out.append(_b(x, 0.0, -0.5, Vector3(0.05, 1.5, 0.05), _FRAME))
	out.append(_b(-0.15, 0.4, -0.5, Vector3(2.1, 1.05, 0.03), _PANEL))
	out.append(_b(1.05, 0.0, 0.3, Vector3(0.3, 0.05, 0.3), _FRAME))
	out.append(_b(1.05, 0.05, 0.3, Vector3(0.04, 1.75, 0.04), _STEEL))
	out.append(_b(1.05, 1.75, 0.3, Vector3(0.34, 0.04, 0.04), _STEEL))
	out.append(_b(1.05, 1.5, 0.3, Vector3(0.1, 0.22, 0.05), _SHEET))
	return out


## A filing cabinet 0.6 x 0.5 m, 1.35 m high, three drawers with handles on its south face.
static func _cabinet() -> Array:
	var out: Array = []
	out.append(_b(0.0, 0.0, 0.0, Vector3(0.6, 1.35, 0.5), _STEEL))
	for i: int in 3:
		var y: float = 0.08 + i * 0.42
		out.append(_b(0.0, y, 0.26, Vector3(0.52, 0.36, 0.03), _FRAME))
		out.append(_b(0.0, y + 0.24, 0.29, Vector3(0.2, 0.04, 0.03), _SHEET))
	return out


## A notice board 1.4 m wide and 0.9 m high, thin, to hang on a wall (give it a y of about 1.1),
## cork in a dark frame with a few pinned sheets.
static func _noticeboard() -> Array:
	var out: Array = []
	out.append(_b(0.0, 0.0, 0.0, Vector3(1.4, 0.9, 0.04), _FRAME))
	out.append(_b(0.0, 0.05, 0.03, Vector3(1.3, 0.8, 0.02), _CORK))
	for sheet: Vector3 in [
		Vector3(-0.45, 0.45, 0.0), Vector3(0.0, 0.5, 0.1), Vector3(0.42, 0.4, 0.0)
	]:
		out.append(_b(sheet.x, sheet.y, 0.05, Vector3(0.28, 0.36, 0.01), _PAPER))
	out.append(_b(-0.1, 0.12, 0.05, Vector3(0.4, 0.2, 0.01), _PAPER))
	return out


## A kit rack 1.7 x 0.5 m, 1.9 m high: a steel frame with three shelves, packs and helmets on
## them.
static func _kitrack() -> Array:
	var out: Array = []
	for x: float in [-0.82, 0.82]:
		out.append(_b(x, 0.0, 0.0, Vector3(0.06, 1.9, 0.5), _STEEL))
	for y: float in [0.1, 0.7, 1.3, 1.85]:
		out.append(_b(0.0, y, 0.0, Vector3(1.7, 0.04, 0.5), _FRAME))
	for x: float in [-0.5, 0.0, 0.5]:
		out.append(_b(x, 0.14, 0.0, Vector3(0.34, 0.5, 0.3), _PACK))
		out.append(_b(x, 0.74, 0.0, Vector3(0.3, 0.2, 0.3), _HELMET))
		out.append(_b(x + 0.03, 1.34, 0.0, Vector3(0.36, 0.42, 0.3), _PACK))
	return out


## A bench 1.6 x 0.4 m, 0.45 m high: a plank on two slab legs.
static func _bench() -> Array:
	var out: Array = []
	out.append(_b(0.0, 0.4, 0.0, Vector3(1.6, 0.05, 0.4), _WOOD))
	for x: float in [-0.65, 0.65]:
		out.append(_b(x, 0.0, 0.0, Vector3(0.06, 0.4, 0.36), _FRAME))
	return out
