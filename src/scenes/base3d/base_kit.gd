class_name BaseKit
extends RefCounted
## The 3D kit the Base is drawn from (M16-08): loads the few Quaternius MegaKit pieces the base
## needs once, tints them like the Gate hall (KitTint), bakes the 0.75 kit scale into each
## Mesh and hands them out by name, ready for a MultiMeshInstance3D. Also the per-piece
## transform helpers, so every builder places pieces the same way.
## Design: docs/content/base-3d.md section 3
##
## Grid: a cell is CELL_M (3 m); cell (x, y) is centred at (x * 3, 0, y * 3), y runs along +z.
## Sides are 0 north (-z), 1 east (+x), 2 south (+z), 3 west (-x); corners are 0 north-west,
## 1 north-east, 2 south-east, 3 south-west.
## A piece with several MeshInstance3D children is merged into one Mesh (one surface per source
## surface, node transforms applied), so a piece is always one MultiMesh mesh.

## One grid cell, metres.
const CELL_M: float = 3.0
## Scale the kit is drawn at: its 4 m modules become exactly one cell.
const KIT_SCALE: float = 0.75
## The kit's native module size, metres.
const MODULE_M: float = 4.0
## Most metallic a base piece may be, and the hall floor's metalness (lighter, worn metal).
const MAX_METAL: float = 0.25
const HALL_METAL: float = 0.4

const FLOOR: StringName = &"floor"
const HALL_FLOOR: StringName = &"hall_floor"
const WALL: StringName = &"wall"
const WALL_CORNER_INNER: StringName = &"wall_corner_inner"
const WALL_CORNER_OUTER: StringName = &"wall_corner_outer"
const SHORT_WALL: StringName = &"short_wall"
const SHORT_CORNER_INNER: StringName = &"short_corner_inner"
const SHORT_CORNER_OUTER: StringName = &"short_corner_outer"
const DOOR_FRAME: StringName = &"door_frame"
const DOOR: StringName = &"door"
## The same frame, heavier and darker steel, for blast doors and bulkheads.
const DOOR_FRAME_BLAST: StringName = &"door_frame_blast"
## Door frames are squeezed to fit a cell edge (3 m) and the wall height (2.25 m); the blast one
## is also thicker.
const FRAME_SCALE: Vector3 = Vector3(0.824, 0.6, 1.0)
const BLAST_FRAME_SCALE: Vector3 = Vector3(0.824, 0.6, 1.8)
## Stairs piece (a 1.5 m wide ramp rising 1.5 m over 3 m, climbing along +z).
const STAIRS: StringName = &"stairs"
## How much lighter a room's floor tile is drawn than the kit's own colour.
const ROOM_FLOOR_LIGHTEN: float = 1.3

const _DIR: String = "res://art/3d/megakit/"
## Piece name -> glTF file.
const PIECES: Dictionary[StringName, String] = {
	FLOOR: "Platform_Simple.gltf",
	HALL_FLOOR: "Platform_DarkPlates.gltf",
	WALL: "WallBand_Straight.gltf",
	WALL_CORNER_INNER: "WallBand_Corner_Square_Inner.gltf",
	WALL_CORNER_OUTER: "WallBand_Corner_Square_Outer.gltf",
	SHORT_WALL: "ShortWall_Simple1_Straight.gltf",
	SHORT_CORNER_INNER: "ShortWall_Simple1_Corner_Inner.gltf",
	SHORT_CORNER_OUTER: "ShortWall_Simple1_Corner_Outer.gltf",
	DOOR_FRAME: "Door_Frame_Square.gltf",
	DOOR: "Door_Metal.gltf",
	DOOR_FRAME_BLAST: "Door_Frame_Square.gltf",
	STAIRS: "Platform_Stairs_4.gltf",
}

var _meshes: Dictionary[StringName, Mesh] = {}
var _cache: Dictionary[Material, Material] = {}


## Loads and tints every piece (once); safe to call again.
func load_all() -> void:
	if not _meshes.is_empty():
		return
	for piece: StringName in PIECES:
		var mesh: Mesh = _build(_DIR + PIECES[piece], _extra_scale(piece))
		_meshes[piece] = _lit(mesh, piece)


## The scaled, tinted Mesh of a piece name (a constant above); null for an unknown name.
func mesh(piece: StringName) -> Mesh:
	load_all()
	return _meshes.get(piece)


## A prop from any glTF file at the kit scale, tinted and matted like the pieces above (the dressing
## props, M16-14); [param key] only picks the finish, so any name that is not a piece gives the
## plain one. Null when the file does not load.
func prop_mesh(path: String, key: StringName = &"prop") -> Mesh:
	return _lit(_build(path, Vector3.ONE), key)


## Bounds of a piece at base scale (metres), for tests and placement checks.
func bounds(piece: StringName) -> AABB:
	var m: Mesh = mesh(piece)
	return m.get_aabb() if m != null else AABB()


## Centre of a cell, on the floor plane.
static func cell_center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * CELL_M, 0.0, cell.y * CELL_M)


## A floor tile in the cell.
static func floor_transform(cell: Vector2i) -> Transform3D:
	return Transform3D(Basis.IDENTITY, cell_center(cell))


## A straight wall (or short wall) on a side of the cell.
static func wall_transform(cell: Vector2i, side: int) -> Transform3D:
	return Transform3D(_yaw(_side_yaw(side)), cell_center(cell))


## A door frame or door in the middle of a side of the cell, facing along that edge.
static func door_transform(cell: Vector2i, side: int) -> Transform3D:
	var edge: Transform3D = wall_transform(cell, side)
	var at: Vector3 = edge * Vector3(-CELL_M * 0.5, 0.0, 0.0)
	return Transform3D(edge.basis * _yaw(PI * 0.5), at)


## A corner piece at a corner of the cell (the kit's corners are 4 m modules centred a
## half-cell in from the corner, so the origin moves there).
static func corner_transform(cell: Vector2i, corner: int) -> Transform3D:
	var basis: Basis = _yaw(-PI * 0.5 * corner)
	return Transform3D(basis, cell_center(cell) + basis * Vector3(CELL_M * 0.5, 0.0, CELL_M * 0.5))


static func _side_yaw(side: int) -> float:
	# West is the pieces' native side; north is -90 degrees, east 180, south 90.
	return [-PI * 0.5, PI, PI * 0.5, 0.0][posmod(side, 4)]


static func _yaw(angle: float) -> Basis:
	return Basis(Vector3.UP, angle)


static func _extra_scale(piece: StringName) -> Vector3:
	if piece == DOOR_FRAME:
		return FRAME_SCALE
	if piece == DOOR_FRAME_BLAST:
		return BLAST_FRAME_SCALE
	return Vector3.ONE


func _build(path: String, extra: Vector3) -> Mesh:
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return null
	var root: Node = scene.instantiate()
	var out: ArrayMesh = ArrayMesh.new()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		_append(out, node as MeshInstance3D, root, extra)
	root.free()
	return out if out.get_surface_count() > 0 else null


func _append(out: ArrayMesh, inst: MeshInstance3D, root: Node, extra: Vector3) -> void:
	if inst.mesh == null:
		return
	var xf: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE * KIT_SCALE), Vector3.ZERO)
	xf = Transform3D(Basis.from_scale(extra), Vector3.ZERO) * xf * _relative(inst, root)
	for i: int in inst.mesh.get_surface_count():
		var arrays: Array = inst.mesh.surface_get_arrays(i)
		_transform_arrays(arrays, xf)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var source: Material = inst.get_active_material(i)
		out.surface_set_material(out.get_surface_count() - 1, KitTint.tint_material(source, _cache))


## The kit's metal is fully metallic, which has no diffuse light and reads black without a
## reflection probe. Takes each surface down to a mostly matte worn metal so the scene lights
## can model it; the hall floor is a lighter worn metal, the room floor a light tile and the
## blast frame a dark heavy steel.
static func _lit(mesh: Mesh, piece: StringName) -> Mesh:
	if mesh == null:
		return null
	for i: int in mesh.get_surface_count():
		var source: BaseMaterial3D = mesh.surface_get_material(i) as BaseMaterial3D
		if source == null:
			continue
		mesh.surface_set_material(i, _finish(source, piece))
	return mesh


static func _finish(source: BaseMaterial3D, piece: StringName) -> BaseMaterial3D:
	var copy: BaseMaterial3D = source.duplicate() as BaseMaterial3D
	var hall: bool = piece == HALL_FLOOR
	copy.metallic = minf(copy.metallic, HALL_METAL if hall else MAX_METAL)
	var gain: float = 1.0
	if hall:
		gain = 2.8
		copy.roughness = 0.7
	elif piece == FLOOR:
		gain = ROOM_FLOOR_LIGHTEN
	elif piece == DOOR_FRAME_BLAST:
		gain = 0.45
	if gain != 1.0:
		var c: Color = copy.albedo_color
		copy.albedo_color = Color(c.r * gain, c.g * gain, c.b * gain)
	return copy


static func _relative(node: Node3D, root: Node) -> Transform3D:
	var xf: Transform3D = Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != root:
		xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


static func _transform_arrays(arrays: Array, xf: Transform3D) -> void:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for v: int in verts.size():
		verts[v] = xf * verts[v]
	arrays[Mesh.ARRAY_VERTEX] = verts
	if arrays[Mesh.ARRAY_NORMAL] != null:
		_transform_normals(arrays, xf.basis)
	if arrays[Mesh.ARRAY_TANGENT] != null:
		_transform_tangents(arrays, xf.basis)


static func _transform_normals(arrays: Array, basis: Basis) -> void:
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var nbasis: Basis = basis.inverse().transposed()
	for n: int in normals.size():
		normals[n] = (nbasis * normals[n]).normalized()
	arrays[Mesh.ARRAY_NORMAL] = normals


static func _transform_tangents(arrays: Array, basis: Basis) -> void:
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
	for t: int in range(0, tangents.size() - 3, 4):
		var d: Vector3 = (
			(basis * Vector3(tangents[t], tangents[t + 1], tangents[t + 2])).normalized()
		)
		tangents[t] = d.x
		tangents[t + 1] = d.y
		tangents[t + 2] = d.z
	arrays[Mesh.ARRAY_TANGENT] = tangents
