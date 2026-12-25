class_name DroneSetPieceMeshesB
extends RefCounted
## The meshes of the set pieces of SHRINE, CROWN, THRESHOLD, CENOTAPH and DISTAFF. Flat-coloured
## primitives, sized by the prop's size and coloured by its colour; the markers of a ring are one
## MultiMesh each, so thousands cost a few draw calls. Static; touches no scene.
## Bible: docs/content/act1-locations.md section 6 (way 2, authored set pieces)

const _EYE: Color = Color("#2c2a28")
const _FRUIT: Color = Color("#e8a23a")
const _SOOT: Color = Color("#1c1917")
const _KELP: Color = Color("#1f4d3a")


## Returns the node of [param prop], or null when its kind is not one of these.
static func build(prop: DronePropSpec) -> Node3D:
	match prop.kind:
		&"shrine_figure":
			return _figure(prop)
		&"flowers":
			return _flowers(prop)
		&"garden_dome":
			return _one(DroneShapes.blob(prop.size, Vector3.ZERO, prop.color, false, 0.2))
		&"lawn":
			return _one(DroneShapes.disc(prop.size.x / 2.0, Vector3.ZERO, prop.color, 1.0, 32))
		&"garden_bed":
			return _bed(prop)
		&"hedge":
			return _one(DroneShapes.blob(prop.size, Vector3(0, prop.size.y * 0.45, 0), prop.color))
		&"deep_light":
			return _one(DroneShapes.blob(prop.size, Vector3.ZERO, prop.color, true))
		&"light_ring":
			return _light_ring(prop)
		&"kelp":
			return _kelp(prop)
		&"stone_heap":
			return _heap(prop)
		&"marker_ring":
			return _marker_ring(prop)
		&"burned_house":
			return _burned_house(prop)
	return null


static func _one(part: MeshInstance3D) -> Node3D:
	var root := Node3D.new()
	root.add_child(part)
	return root


## A standing figure cut from stone: a body, shoulders, a head with eye slits, and where the
## mouth was a pale chiselled-flat patch.
static func _figure(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var size: Vector3 = prop.size
	var body: float = size.y * 0.68
	root.add_child(
		DroneShapes.cylinder(size.x * 0.34, size.x * 0.5, body, Vector3.ZERO, prop.color, 8)
	)
	root.add_child(
		DroneShapes.box(
			Vector3(size.x * 1.05, size.y * 0.1, size.z * 0.7),
			Vector3(0, body * 0.95, 0),
			prop.color
		)
	)
	var head_at := Vector3(0, size.y * 0.8, 0)
	root.add_child(
		DroneShapes.blob(
			Vector3(size.x * 0.52, size.y * 0.26, size.z * 0.55),
			head_at,
			prop.color.lightened(0.04)
		)
	)
	var face: float = size.z * 0.27
	for eye: float in [-0.1, 0.1]:
		root.add_child(
			DroneShapes.box(
				Vector3(0.1, 0.04, 0.04), head_at + Vector3(eye * size.x, size.y * 0.03, face), _EYE
			)
		)
	root.add_child(
		DroneShapes.box(
			Vector3(size.x * 0.24, size.y * 0.06, 0.05),
			head_at + Vector3(0, -size.y * 0.06, face * 0.95),
			prop.color.lightened(0.28)
		)
	)
	return root


## A small cluster of flowers.
static func _flowers(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	for index: int in 6:
		var angle: float = index * 1.05
		var at := (
			Vector3(sin(angle), 0.1, cos(angle)) * prop.size.x * 0.35 * (0.4 + index % 3 * 0.3)
		)
		root.add_child(DroneShapes.blob(Vector3(0.16, 0.14, 0.16), at, prop.color))
	return root


## A garden bed: a green mound with fruit among the leaves.
static func _bed(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	root.add_child(DroneShapes.box(prop.size, Vector3(0, prop.size.y / 2.0, 0), prop.color))
	for index: int in 7:
		var x: float = (index - 3.0) * prop.size.x / 7.5
		root.add_child(
			DroneShapes.blob(
				Vector3(0.28, 0.24, 0.28),
				Vector3(x, prop.size.y + 0.05, 0.2 * (index % 2 - 0.5)),
				_FRUIT
			)
		)
	return root


## A ring of light round a point (a pattern in the water), glowing and faint.
static func _light_ring(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	for index: int in 5:
		var angle: float = TAU * index / 5.0
		root.add_child(
			DroneShapes.blob(
				Vector3.ONE * 0.28,
				Vector3(sin(angle), 0, cos(angle)) * 0.9,
				prop.color.darkened(0.2),
				true
			)
		)
	return root


## A strand of kelp, a few leaning blades.
static func _kelp(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	for index: int in 3:
		var blade: MeshInstance3D = DroneShapes.cylinder(
			0.03,
			0.1,
			prop.size.y * (0.7 + index * 0.15),
			Vector3((index - 1) * 0.25, 0, 0),
			_KELP,
			4
		)
		blade.rotation.z = (index - 1) * 0.12
		root.add_child(blade)
	return root


## A heap of stones: one big mound with rubble blobs piled on it.
static func _heap(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	root.add_child(DroneShapes.blob(prop.size, Vector3(0, prop.size.y * 0.25, 0), prop.color))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(prop.position.x * 100.0) + 3
	for _index: int in 22:
		var angle: float = rng.randf() * TAU
		var spread: float = rng.randf_range(0.1, 0.5)
		var at := Vector3(sin(angle) * prop.size.x * spread, 0, cos(angle) * prop.size.z * spread)
		at.y = prop.size.y * (0.55 - spread * 0.7)
		var size: float = rng.randf_range(0.5, 1.2)
		root.add_child(
			DroneShapes.blob(
				Vector3(size, size * 0.7, size),
				at,
				prop.color.lightened(rng.randf_range(-0.05, 0.12))
			)
		)
	return root


## One ring of markers round the Ring, each a slab facing inward carved with a dark Ring and a
## closed eye; a gap on the Drone's side (centred on the prop's own turn, which the renderer
## applies) keeps the Ring in view.
static func _marker_ring(prop: DronePropSpec) -> Node3D:
	var radius: float = prop.size.x
	var gap: float = asin(minf(1.0, 5.0 / radius))
	var count: int = int(TAU * radius / 1.15)
	var slab := BoxMesh.new()
	slab.size = Vector3(0.62, prop.size.y, 0.2)
	slab.material = DroneShapes.material(prop.color)
	var carving := BoxMesh.new()
	carving.size = Vector3(0.3, 0.3, 0.02)
	carving.material = DroneShapes.material(_EYE)
	var slabs := _multi(slab)
	var marks := _multi(carving)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(radius * 10.0) + 11
	var kept: int = 0
	for index: int in count:
		var angle: float = TAU * index / count + rng.randf_range(-0.03, 0.03)
		if absf(angle_difference(angle, 0.0)) < gap:
			continue
		var tilt: float = rng.randf_range(-0.1, 0.1)
		var facing: Basis = Basis(Vector3.UP, angle + PI).rotated(Vector3.BACK, tilt)
		var at := Vector3(sin(angle), 0, cos(angle)) * radius
		var lean := Transform3D(
			facing, at + Vector3(0, prop.size.y / 2.0 * rng.randf_range(0.8, 1.0), 0)
		)
		slabs.multimesh.set_instance_transform(kept, lean)
		marks.multimesh.set_instance_transform(
			kept, Transform3D(facing, lean.origin + facing * Vector3(0, prop.size.y * 0.1, 0.11))
		)
		kept += 1
	slabs.multimesh.visible_instance_count = kept
	marks.multimesh.visible_instance_count = kept
	var root := Node3D.new()
	root.add_child(slabs)
	root.add_child(marks)
	return root


static func _multi(mesh: Mesh) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = 300
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	return node


## A house without its roof: a front with a doorway, two gables, a low back wall, soot over the
## door and on the floor, and one charred beam across the walls.
static func _burned_house(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var size: Vector3 = prop.size
	var thick: float = 0.35
	var door: float = 1.1
	var side: float = (size.x - door) / 2.0
	var front: float = size.z / 2.0
	for turn: float in [-1.0, 1.0]:
		var wall := Vector3(side, size.y * (0.85 + turn * 0.15), thick)
		var at := Vector3(turn * (door + side) / 2.0, wall.y / 2.0, front)
		root.add_child(DroneShapes.box(wall, at, prop.color))
		var gable := Vector3(thick, size.y * (0.9 - turn * 0.2), size.z)
		var gable_at := Vector3(turn * size.x / 2.0, gable.y / 2.0, 0)
		root.add_child(DroneShapes.box(gable, gable_at, prop.color.darkened(0.12)))
	var back := Vector3(size.x, size.y * 0.55, thick)
	root.add_child(DroneShapes.box(back, Vector3(0, back.y / 2.0, -front), prop.color))
	var lintel := Vector3(door + 0.5, 0.3, thick * 1.2)
	root.add_child(DroneShapes.box(lintel, Vector3(0, size.y * 0.68, front), _SOOT))
	root.add_child(
		DroneShapes.box(Vector3(size.x, 0.12, size.z), Vector3(0, 0.05, 0), _SOOT.lightened(0.08))
	)
	var beam: MeshInstance3D = DroneShapes.box(
		Vector3(size.x * 1.05, 0.22, 0.22), Vector3(0, size.y * 0.62, 0), _SOOT
	)
	beam.rotation.z = 0.28
	root.add_child(beam)
	return root
