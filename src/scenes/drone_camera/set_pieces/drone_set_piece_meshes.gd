class_name DroneSetPieceMeshes
extends RefCounted
## The meshes of the set pieces of SILL, MILESTONE, GLASSFIELD, BELLWORKS and LANTERN, and the
## dispatcher for all of them (the rest are in DroneSetPieceMeshesB). Flat-coloured primitives,
## sized by the prop's size and coloured by its colour. Static; touches no scene.
## Bible: docs/content/act1-locations.md section 6 (way 2, authored set pieces)

const _GROOVE: Color = Color("#4b4a47")
const _CLOTH: Color = Color("#b8382c")
const _BRICK: Color = Color("#8c4a36")
const _LAMP: Color = Color("#ffb85c")

static var _glass: StandardMaterial3D = null


## Returns the node of [param prop], or null when its kind is not a set piece's.
static func build(prop: DronePropSpec) -> Node3D:
	match prop.kind:
		&"sill_slab":
			return _sill_slab(prop)
		&"bronze_peg":
			return _peg(prop)
		&"glass_ring":
			return _glass_ring(prop)
		&"glass_shard":
			return _holder([_shard(prop.size, Vector3.ZERO, prop.color)])
		&"broken_bell":
			return _bell(prop)
		&"bricked_door":
			return _bricked_door(prop)
		&"lantern_platform":
			return _platform(prop)
	return DroneSetPieceMeshesB.build(prop)


## A node holding [param parts].
static func _holder(parts: Array[MeshInstance3D]) -> Node3D:
	var root := Node3D.new()
	for part: MeshInstance3D in parts:
		root.add_child(part)
	return root


static func _glass_material() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = Color("#2f7f76")
		_glass.emission_enabled = true
		_glass.emission = Color("#0c3a36")
		_glass.metallic = 0.7
		_glass.metallic_specular = 0.9
		_glass.roughness = 0.12
	return _glass


## A worn slab on a plinth: faint rows of carvings, a lighter chipped top.
static func _sill_slab(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var size: Vector3 = prop.size
	root.add_child(
		DroneShapes.box(
			Vector3(size.x * 1.25, 0.4, size.z * 2.4), Vector3(0, 0.2, 0), prop.color.darkened(0.15)
		)
	)
	root.add_child(DroneShapes.box(size, Vector3(0, size.y / 2.0 + 0.4, 0), prop.color))
	root.add_child(
		DroneShapes.box(
			Vector3(size.x * 0.4, 0.3, size.z), Vector3(size.x * 0.3, size.y + 0.5, 0), prop.color
		)
	)
	var face: float = size.z / 2.0 + 0.012
	for row: int in 7:
		var width: float = size.x * (0.82 - (row % 3) * 0.14)
		var line := Vector3(width, size.y * 0.035, 0.03)
		var at := Vector3((row % 2) * 0.1 - 0.05, 0.4 + size.y * (0.14 + row * 0.115), face)
		root.add_child(DroneShapes.box(line, at, _GROOVE))
	return root


## A bronze peg tied with a scrap of cloth.
static func _peg(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	root.add_child(
		DroneShapes.cylinder(
			prop.size.x * 0.4, prop.size.x * 0.5, prop.size.y, Vector3.ZERO, prop.color, 6
		)
	)
	var cloth := Vector3(0.05, 0.14, 0.2)
	root.add_child(DroneShapes.box(cloth, Vector3(0, prop.size.y * 0.85, 0.12), _CLOTH))
	return root


## A disc of fused glass with a rim of glassy ripples and cracks across it.
static func _glass_ring(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var radius: float = prop.size.x / 2.0
	var disc: MeshInstance3D = DroneShapes.disc(radius, Vector3.ZERO, prop.color, 1.0, 40)
	(disc.mesh as CylinderMesh).material = _glass_material()
	root.add_child(disc)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(prop.yaw * 1000.0) + 7
	for _index: int in 26:
		var angle: float = rng.randf() * TAU
		var from: float = rng.randf_range(radius * 0.2, radius * 0.9)
		var crack := Vector3(rng.randf_range(2.0, 6.0), 0.02, 0.06)
		var at := Vector3(sin(angle) * from, 0.02, cos(angle) * from)
		var line: MeshInstance3D = DroneShapes.box(crack, at, prop.color.lightened(0.45))
		line.rotation.y = rng.randf() * PI
		root.add_child(line)
	for index: int in 36:
		var angle: float = TAU * index / 36.0
		var edge := Vector3(sin(angle), 0.0, cos(angle)) * (radius - 0.5)
		root.add_child(_shard(Vector3(0.6, rng.randf_range(0.3, 0.8), 0.4), edge, prop.color))
	return root


## A jagged glass spike.
static func _shard(size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var node: MeshInstance3D = DroneShapes.cylinder(0.0, size.x * 0.5, size.y, at, colour, 4)
	(node.mesh as CylinderMesh).material = _glass_material()
	node.rotation.z = 0.15
	return node


## A bronze bell on its side, its mouth open to one side, the clapper gone.
static func _bell(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.add_child(
		DroneShapes.cylinder(
			prop.size.x * 0.28, prop.size.x * 0.5, prop.size.y, Vector3.ZERO, prop.color, 10
		)
	)
	body.add_child(
		DroneShapes.cylinder(
			0.05,
			prop.size.x * 0.1,
			prop.size.y * 0.2,
			Vector3(0, prop.size.y, 0),
			prop.color.darkened(0.3),
			6
		)
	)
	var mouth: MeshInstance3D = DroneShapes.disc(
		prop.size.x * 0.4, Vector3(0, 0.03, 0), Color("#1d1710"), 1.0, 10
	)
	body.add_child(mouth)
	body.rotation.z = 1.0 + sin(prop.position.x * 3.0) * 0.3
	body.position = Vector3(0, prop.size.x * 0.5, 0)
	root.add_child(body)
	return root


## A wall with a doorway filled in with brick, bricked from the outside (the brick stands proud).
static func _bricked_door(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var size: Vector3 = prop.size
	root.add_child(
		DroneShapes.box(
			Vector3(size.x * 1.6, size.y, size.z), Vector3(0, size.y / 2.0, 0), prop.color
		)
	)
	var fill := Vector3(size.x * 0.5, size.y * 0.8, size.z * 0.5)
	root.add_child(DroneShapes.box(fill, Vector3(0, fill.y / 2.0, size.z * 0.45), _BRICK))
	for row: int in 5:
		var course := Vector3(fill.x, 0.04, 0.02)
		root.add_child(
			DroneShapes.box(course, Vector3(0, 0.3 + row * 0.38, size.z * 0.71), _GROOVE)
		)
	return root


## A plank deck high on four trunks, with rails, a ladder to the ground, and a lamp in a niche.
static func _platform(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var half := Vector2(prop.size.x, prop.size.z) / 2.0
	var top: float = prop.size.y
	var wood: Color = prop.color
	root.add_child(
		DroneShapes.box(
			Vector3(prop.size.x, 0.35, prop.size.z), Vector3(0, top - 0.18, 0), wood.lightened(0.1)
		)
	)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at := Vector3(corner.x * (half.x - 0.5), 0, corner.y * (half.y - 0.5))
		root.add_child(DroneShapes.cylinder(0.45, 0.65, top - 0.3, at, wood.darkened(0.2), 8))
	for side: float in [-1.0, 1.0]:
		root.add_child(
			DroneShapes.box(
				Vector3(0.12, 0.9, prop.size.z), Vector3(side * (half.x - 0.1), top + 0.45, 0), wood
			)
		)
	root.add_child(
		DroneShapes.box(
			Vector3(prop.size.x, 0.9, 0.12), Vector3(0, top + 0.45, -half.y + 0.1), wood
		)
	)
	root.add_child(
		DroneShapes.box(
			Vector3(1.6, 1.6, 0.9),
			Vector3(half.x - 1.5, top + 0.8, -half.y + 0.55),
			wood.darkened(0.3)
		)
	)
	root.add_child(
		DroneShapes.blob(
			Vector3(0.35, 0.45, 0.35),
			Vector3(half.x - 1.5, top + 0.95, -half.y + 0.95),
			_LAMP,
			true
		)
	)
	var ladder_at := Vector3(-half.x + 1.2, top / 2.0, half.y - 0.05)
	for rail: float in [-0.3, 0.3]:
		root.add_child(
			DroneShapes.box(
				Vector3(0.07, top, 0.07), ladder_at + Vector3(rail, 0, 0), wood.darkened(0.3)
			)
		)
	for rung: int in int(top / 0.6):
		root.add_child(
			DroneShapes.box(
				Vector3(0.6, 0.05, 0.05),
				Vector3(ladder_at.x, 0.4 + rung * 0.6, ladder_at.z),
				wood.darkened(0.3)
			)
		)
	return root
