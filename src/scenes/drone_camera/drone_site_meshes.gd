class_name DroneSiteMeshes
extends RefCounted
## The meshes of the Drone set's made and strange props: ruins and carvings, the Ring's site (a
## ledge, mounds, a canopy, an ice arch, a pool, a dome), guards and anomaly lights. Flat-coloured
## primitives, sized by the prop's size and coloured by its colour. Static; touches no scene.
## Bible: docs/content/location-record.md section 4 (photo cues)

const _GROOVE: Color = Color("#1c1d1f")
const _ICE_ALPHA: float = 0.78


## Returns the node of [param prop], or null when its kind is not one of these.
static func build(prop: DronePropSpec) -> Node3D:
	match prop.kind:
		&"ruin_wall":
			return _wall(prop)
		&"ruin_column":
			return _column(prop)
		&"stone_block":
			return _one(DroneShapes.box(prop.size, Vector3(0, prop.size.y / 2.0, 0), prop.color))
		&"carved_slab":
			return _slab(prop)
		&"ledge":
			return _ledge(prop)
		&"mound":
			return _one(DroneShapes.blob(prop.size, Vector3(0, prop.size.y * 0.3, 0), prop.color))
		&"canopy_leaves":
			return _one(DroneShapes.blob(prop.size, Vector3.ZERO, prop.color))
		&"ice_arch":
			return _ice_arch(prop)
		&"ring_pool":
			return _one(DroneShapes.disc(prop.size.x / 2.0, Vector3.ZERO, prop.color, 0.7, 32))
		&"seabed_roof":
			return _one(DroneShapes.disc(prop.size.x / 2.0, Vector3.ZERO, prop.color, 0.55, 32))
		&"dome":
			return _one(DroneShapes.blob(prop.size, Vector3.ZERO, prop.color, false, 0.32))
		&"guard":
			return _guard(prop)
		&"odd_light":
			return _one(DroneShapes.blob(prop.size, Vector3.ZERO, prop.color, true))
		&"light_beam":
			var beam: MeshInstance3D = DroneShapes.cylinder(
				prop.size.x / 2.0, prop.size.x / 2.0, prop.size.y, Vector3.ZERO, prop.color, 8
			)
			(beam.mesh as CylinderMesh).material = DroneShapes.material(prop.color, true, 0.35)
			return _one(beam)
	return null


static func _one(part: MeshInstance3D) -> Node3D:
	var root := Node3D.new()
	root.add_child(part)
	return root


## A broken wall: a long course of blocks with a gap and a stump.
static func _wall(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var long: float = prop.size.x
	var thick: float = prop.size.z
	root.add_child(
		DroneShapes.box(
			Vector3(long * 0.45, prop.size.y, thick),
			Vector3(-long * 0.275, prop.size.y / 2.0, 0),
			prop.color
		)
	)
	root.add_child(
		DroneShapes.box(
			Vector3(long * 0.3, prop.size.y * 0.45, thick),
			Vector3(long * 0.35, prop.size.y * 0.225, 0),
			prop.color
		)
	)
	root.add_child(
		DroneShapes.box(
			Vector3(long * 0.12, prop.size.y * 0.18, thick),
			Vector3(long * 0.06, prop.size.y * 0.09, 0),
			prop.color
		)
	)
	return root


## A column with a broken top and its fallen drum beside it.
static func _column(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	root.add_child(
		DroneShapes.cylinder(
			prop.size.x * 0.4, prop.size.x * 0.5, prop.size.y, Vector3.ZERO, prop.color, 8
		)
	)
	var drum := DroneShapes.cylinder(
		prop.size.x * 0.4,
		prop.size.x * 0.4,
		prop.size.y * 0.25,
		Vector3(prop.size.x * 1.1, prop.size.x * 0.4, 0),
		prop.color,
		8
	)
	drum.rotation.z = PI / 2.0
	root.add_child(drum)
	return root


## A standing slab whose face is cut with dark carved lines.
static func _slab(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	root.add_child(DroneShapes.box(prop.size, Vector3(0, prop.size.y / 2.0, 0), prop.color))
	var face: float = prop.size.z / 2.0 + 0.01
	for row: int in 4:
		var y: float = prop.size.y * (0.2 + row * 0.2)
		var line := Vector3(prop.size.x * (0.7 - row * 0.1), prop.size.y * 0.05, 0.04)
		root.add_child(DroneShapes.box(line, Vector3(0, y, face), _GROOVE))
	return root


## A rock shelf the Ring stands on, with a lower step in front.
static func _ledge(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	root.add_child(DroneShapes.box(prop.size, Vector3(0, prop.size.y / 2.0, 0), prop.color))
	var step := Vector3(prop.size.x * 0.7, prop.size.y * 0.5, prop.size.z * 0.4)
	root.add_child(
		DroneShapes.box(
			step, Vector3(0, step.y / 2.0, prop.size.z * 0.6), prop.color.darkened(0.12)
		)
	)
	return root


## An ice cave: two walls, a roof and a back wall around the Ring, open to the camera.
static func _ice_arch(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var half: Vector3 = prop.size / 2.0
	var wall: float = 1.4
	var colour := Color(prop.color)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * (half.x - wall / 2.0), half.y / 2.0, 0)
		root.add_child(_ice_block(Vector3(wall, half.y, prop.size.z), at, colour))
	var roof_at := Vector3(0, prop.size.y - wall / 2.0, 0)
	root.add_child(_ice_block(Vector3(prop.size.x, wall, prop.size.z), roof_at, colour))
	var back_at := Vector3(0, half.y / 2.0 + wall / 2.0, -half.z)
	root.add_child(
		_ice_block(Vector3(prop.size.x, prop.size.y - wall, wall), back_at, colour.darkened(0.1))
	)
	return root


static func _ice_block(size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var node: MeshInstance3D = DroneShapes.box(size, at, colour)
	(node.mesh as BoxMesh).material = DroneShapes.material(colour, false, _ICE_ALPHA)
	return node


## A soldier standing at the Ring with a rifle across the body.
static func _guard(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var figure: Node3D = SetKit.figure(&"soldier")
	figure.scale = Vector3.ONE * (prop.size.y / 1.41)
	root.add_child(figure)
	var rifle := Vector3(0.05, 0.07, 0.8) * (prop.size.y / 1.41)
	root.add_child(DroneShapes.box(rifle, Vector3(0.2, prop.size.y * 0.62, 0.15), Color("#2c2f2b")))
	return root
