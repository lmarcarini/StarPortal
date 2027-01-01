class_name PersonFieldProps
extends RefCounted
## The things a team uses out on a world, in the Drone set's flat-coloured shapes: what the hands
## hold ("prop", and a smaller "tool" in the right hand) and what stands on the ground in front
## ("ground", from the feet). Metres; +z is ahead and +x the person's left, as
## tools/people/field.py places them.
## Bible: docs/content/location-record.md section 4 (A team in the picture)

const PROP: StringName = &"prop"
const TOOL: StringName = &"tool"
const GROUND: StringName = &"ground"

const _DARK := Color("23262b")
const _STEEL := Color("7c848c")
const _CASE := Color("4f5a48")
const _ORANGE := Color("c96a2a")
const _PAPER := Color("e4dfd0")
const _WOOD := Color("7a5636")
const _SCREEN := Color("8fd6e8")
const _EARTH := Color("5b4636")


## The things of [param pose] (a [PersonField] movement) by where they go; empty for none.
static func of(pose: StringName) -> Dictionary[StringName, Node3D]:
	match pose:
		PersonField.PHOTO:
			return {PROP: _camera()}
		PersonField.SCAN:
			return {PROP: _binoculars()}
		PersonField.GUARD:
			return {PROP: _rifle()}
		PersonField.TABLET:
			return {PROP: _tablet()}
		PersonField.NOTES:
			return {PROP: _clipboard(), TOOL: _pen()}
		PersonField.RADIO:
			return {PROP: _radio()}
		PersonField.SCOPE:
			return {GROUND: _scope()}
		PersonField.LAPTOP:
			return {GROUND: _laptop()}
		PersonField.SAMPLE:
			return {PROP: _jar(), TOOL: _trowel(), GROUND: _sample_box()}
		PersonField.BRUSH:
			return {TOOL: _brush(), GROUND: _find()}
		PersonField.KIT:
			return {GROUND: _kit()}
	return {}


static func _group(parts: Array[MeshInstance3D]) -> Node3D:
	var root := Node3D.new()
	for part: MeshInstance3D in parts:
		root.add_child(part)
	return root


static func _box(x: float, y: float, z: float, at: Vector3, color: Color) -> MeshInstance3D:
	return DroneShapes.box(Vector3(x, y, z), at, color)


## A tube of [param radius] from [param from] to [param to].
static func _rod(from: Vector3, to: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var rod: MeshInstance3D = DroneShapes.cylinder(
		radius, radius, from.distance_to(to), Vector3.ZERO, color
	)
	var way: Vector3 = (to - from).normalized()
	rod.basis = Basis(Quaternion(Vector3.UP, way))
	rod.position = (from + to) * 0.5
	return rod


## A screen that glows whatever the light.
static func _screen(x: float, y: float, at: Vector3) -> MeshInstance3D:
	var screen: MeshInstance3D = _box(x, y, 0.004, at, _SCREEN)
	screen.mesh.surface_set_material(0, DroneShapes.material(_SCREEN, true))
	return screen


static func _camera() -> Node3D:
	return _group(
		[
			_box(0.15, 0.095, 0.06, Vector3.ZERO, _DARK),
			_box(0.05, 0.03, 0.05, Vector3(0, 0.06, 0), _DARK),
			_rod(Vector3(0, -0.005, 0.03), Vector3(0, -0.005, 0.14), 0.038, _DARK),
			_rod(Vector3(0, -0.005, 0.10), Vector3(0, -0.005, 0.12), 0.042, _STEEL),
			_screen(0.08, 0.055, Vector3(0, -0.005, -0.032)),
		]
	)


static func _binoculars() -> Node3D:
	var parts: Array[MeshInstance3D] = [_box(0.05, 0.03, 0.06, Vector3(0, 0, 0.06), _DARK)]
	for side: float in [-1.0, 1.0]:
		var near := Vector3(side * 0.035, 0, 0)
		parts.append(_rod(near, near + Vector3(0, 0, 0.07), 0.022, _DARK))
		parts.append(
			_rod(near + Vector3(0, 0, 0.07), near + Vector3(side * 0.01, 0, 0.16), 0.034, _CASE)
		)
	return _group(parts)


static func _rifle() -> Node3D:
	return _group(
		[
			_box(0.045, 0.075, 0.30, Vector3(0, 0, -0.02), _DARK),
			_box(0.04, 0.09, 0.20, Vector3(0, -0.015, -0.29), _DARK),
			_box(0.05, 0.055, 0.22, Vector3(0, 0.005, 0.22), _STEEL.darkened(0.45)),
			_rod(Vector3(0, 0.01, 0.30), Vector3(0, 0.01, 0.50), 0.012, _DARK),
			_box(0.03, 0.17, 0.055, Vector3(0, -0.11, 0.03), _DARK),
			_box(0.032, 0.10, 0.04, Vector3(0, -0.075, -0.13), _DARK),
			_rod(Vector3(0, 0.065, -0.05), Vector3(0, 0.065, 0.10), 0.02, _DARK),
		]
	)


static func _tablet() -> Node3D:
	return _group(
		[
			_box(0.28, 0.20, 0.016, Vector3.ZERO, _DARK),
			_screen(0.25, 0.17, Vector3(0, 0, -0.009)),
		]
	)


static func _clipboard() -> Node3D:
	return _group(
		[
			_box(0.23, 0.31, 0.01, Vector3.ZERO, _WOOD),
			_box(0.20, 0.26, 0.004, Vector3(0, -0.01, -0.007), _PAPER),
			_box(0.08, 0.03, 0.02, Vector3(0, 0.14, -0.008), _STEEL),
		]
	)


static func _pen() -> Node3D:
	return _group([_rod(Vector3(0, 0.07, 0), Vector3(0, -0.07, 0), 0.006, _DARK)])


static func _radio() -> Node3D:
	return _group(
		[
			_box(0.055, 0.13, 0.035, Vector3.ZERO, _DARK),
			_rod(Vector3(0.018, 0.06, 0), Vector3(0.018, 0.21, 0), 0.006, _DARK),
			_box(0.035, 0.025, 0.004, Vector3(0, 0.035, -0.018), _ORANGE),
		]
	)


static func _scope() -> Node3D:
	var head := Vector3(0, 1.40, 0.54)
	var parts: Array[MeshInstance3D] = [
		_box(0.15, 0.17, 0.13, head, _ORANGE),
		_rod(head + Vector3(0, 0.02, -0.11), head + Vector3(0, 0.02, 0.17), 0.035, _DARK),
		_rod(head + Vector3(0, -0.14, 0), head + Vector3(0, -0.08, 0), 0.06, _STEEL),
	]
	for index: int in 3:
		var way: Vector3 = Vector3(0, 0, 1).rotated(Vector3.UP, TAU * index / 3.0)
		var foot := Vector3(way.x * 0.36, -0.06, head.z + way.z * 0.36)
		parts.append(_rod(head + Vector3(0, -0.13, 0) + way * 0.04, foot, 0.016, _STEEL))
	return _group(parts)


static func _laptop() -> Node3D:
	var lid: MeshInstance3D = _box(0.34, 0.23, 0.012, Vector3(0, 0.505, 0.62), _DARK)
	lid.rotation.x = 0.28
	var screen: MeshInstance3D = _screen(0.31, 0.20, Vector3(0, 0.505, 0.612))
	screen.rotation.x = 0.28
	return _group(
		[
			_box(0.56, 0.42, 0.40, Vector3(0, 0.16, 0.50), _CASE),
			_box(0.57, 0.02, 0.41, Vector3(0, 0.27, 0.50), _DARK),
			_box(0.34, 0.02, 0.24, Vector3(0, 0.38, 0.46), _DARK),
			_box(0.28, 0.006, 0.10, Vector3(0, 0.392, 0.48), _STEEL),
			lid,
			screen,
		]
	)


static func _jar() -> Node3D:
	return _group(
		[
			_rod(Vector3(0, -0.06, 0), Vector3(0, 0.05, 0), 0.04, _PAPER),
			_rod(Vector3(0, -0.055, 0), Vector3(0, 0.0, 0), 0.042, _EARTH),
		]
	)


static func _trowel() -> Node3D:
	return _group(
		[
			_rod(Vector3(0, 0.05, 0), Vector3(0, -0.06, 0), 0.014, _ORANGE),
			_box(0.06, 0.12, 0.008, Vector3(0, -0.12, 0), _STEEL),
		]
	)


static func _sample_box() -> Node3D:
	var at := Vector3(0.48, 0.07, 0.42)
	var parts: Array[MeshInstance3D] = [_box(0.26, 0.26, 0.38, at, _CASE)]
	for index: int in 3:
		var foot: Vector3 = at + Vector3(0, 0.12, (index - 1) * 0.11)
		parts.append(_rod(foot, foot + Vector3(0, 0.08, 0), 0.035, _PAPER))
		parts.append(_rod(foot + Vector3(0, 0.08, 0), foot + Vector3(0, 0.10, 0), 0.037, _ORANGE))
	return _group(parts)


static func _brush() -> Node3D:
	return _group(
		[
			_rod(Vector3(0, 0.07, 0), Vector3(0, -0.06, 0), 0.012, _WOOD),
			_box(0.05, 0.02, 0.022, Vector3(0, -0.07, 0), _STEEL),
			_box(0.055, 0.06, 0.02, Vector3(0, -0.105, 0), _PAPER),
		]
	)


## A carved stone half out of the ground, with a small flag beside it.
static func _find() -> Node3D:
	var stone: MeshInstance3D = _box(0.34, 0.16, 0.26, Vector3(-0.10, 0.02, 0.62), _STEEL)
	stone.rotation = Vector3(0.10, 0.5, 0.06)
	var rod_foot := Vector3(0.28, -0.05, 0.62)
	return _group(
		[
			stone,
			_rod(rod_foot, rod_foot + Vector3(0, 0.45, 0), 0.006, _STEEL),
			_box(0.12, 0.08, 0.004, rod_foot + Vector3(0.06, 0.41, 0), _ORANGE),
		]
	)


static func _kit() -> Node3D:
	var lid: MeshInstance3D = _box(0.46, 0.26, 0.03, Vector3(0, 0.30, 0.71), _CASE)
	lid.rotation.x = 0.25
	return _group(
		[
			_box(0.46, 0.24, 0.30, Vector3(0, 0.06, 0.52), _CASE),
			_box(0.42, 0.01, 0.26, Vector3(0, 0.182, 0.52), _DARK),
			_box(0.10, 0.05, 0.16, Vector3(-0.13, 0.20, 0.52), _PAPER),
			_box(0.08, 0.05, 0.10, Vector3(0.0, 0.20, 0.56), _ORANGE),
			_rod(Vector3(0.10, 0.20, 0.44), Vector3(0.14, 0.20, 0.60), 0.016, _STEEL),
			lid,
		]
	)
