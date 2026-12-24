class_name DroneNatureMeshes
extends RefCounted
## The meshes of the Drone set's living and natural props: trees, fungus, shrubs, bare rocks,
## cracks, water and the signs of animals. Each is a few primitives in flat colours, sized by the
## prop's size and coloured by its colour. Static; touches no scene.
## Bible: docs/content/location-record.md section 4 (photo cues)

const _TRUNK: Color = Color("#4a3a2a")
const _BONE: Color = Color("#d9d3bf")
const _SKIN: Color = Color("#5b4630")
const _WATER_ALPHA: float = 0.92


## Returns the node of [param prop], or null when its kind is not a natural one.
static func build(prop: DronePropSpec) -> Node3D:
	match prop.kind:
		&"tree":
			return _tree(prop)
		&"fungus":
			return _fungus(prop)
		&"shrub":
			return _shrub(prop)
		&"tuft":
			return _tuft(prop)
		&"rock":
			return _rock(prop)
		&"crack":
			return _holder(
				[DroneShapes.box(prop.size, Vector3(0, prop.size.y / 2.0, 0), prop.color)]
			)
		&"pond":
			return _pond(prop)
		&"lake", &"sea":
			return _holder(
				[
					DroneShapes.disc(
						prop.size.x / 2.0, Vector3.ZERO, prop.color, _WATER_ALPHA, _sides(prop)
					)
				]
			)
		&"river":
			return _holder(
				[DroneShapes.box(prop.size, Vector3(0, -prop.size.y / 2.0, 0), prop.color)]
			)
		&"tracks":
			return _tracks(prop)
		&"bones":
			return _bones(prop)
		&"nest":
			return _nest(prop)
		&"animal":
			return _animal(prop)
	return null


## Still water: it mirrors the sky, so the light on the land does not tint it.
static func _pond(prop: DronePropSpec) -> Node3D:
	var pond: MeshInstance3D = DroneShapes.disc(
		prop.size.x / 2.0, Vector3.ZERO, prop.color, _WATER_ALPHA, _sides(prop)
	)
	(pond.mesh as CylinderMesh).material = DroneShapes.material(prop.color, true, _WATER_ALPHA)
	return _holder([pond])


## A bare rock: a low blob wearing the rock texture over its colour.
static func _rock(prop: DronePropSpec) -> Node3D:
	var rock: MeshInstance3D = DroneShapes.blob(
		prop.size, Vector3(0, prop.size.y * 0.4, 0), prop.color
	)
	rock.material_override = DroneGroundSurfaces.textured(prop.color, DroneGroundSurfaces.ROCK)
	return _holder([rock])


static func _sides(prop: DronePropSpec) -> int:
	return 32 if prop.kind != &"pond" else 24


static func _holder(parts: Array[MeshInstance3D]) -> Node3D:
	var root := Node3D.new()
	for part: MeshInstance3D in parts:
		root.add_child(part)
	return root


static func _tree(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var trunk_height: float = prop.size.y * 0.45
	root.add_child(
		DroneShapes.cylinder(
			prop.size.x * 0.08, prop.size.x * 0.13, trunk_height, Vector3.ZERO, _TRUNK, 5
		)
	)
	var crown: float = prop.size.y - trunk_height * 0.7
	root.add_child(
		DroneShapes.cylinder(
			0.0, prop.size.x * 0.5, crown, Vector3(0, trunk_height * 0.7, 0), prop.color, 7
		)
	)
	return root


static func _fungus(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	root.add_child(
		DroneShapes.cylinder(
			prop.size.x * 0.1, prop.size.x * 0.14, prop.size.y * 0.7, Vector3.ZERO, _BONE, 6
		)
	)
	var cap := Vector3(prop.size.x, prop.size.y * 0.45, prop.size.x)
	root.add_child(DroneShapes.blob(cap, Vector3(0, prop.size.y * 0.75, 0), prop.color))
	return root


static func _shrub(prop: DronePropSpec) -> Node3D:
	return _holder([DroneShapes.blob(prop.size, Vector3(0, prop.size.y * 0.4, 0), prop.color)])


static func _tuft(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	for index: int in 3:
		var lean: float = (index - 1) * prop.size.x * 0.25
		root.add_child(
			DroneShapes.cylinder(
				0.0, prop.size.x * 0.12, prop.size.y, Vector3(lean, 0, 0), prop.color, 4
			)
		)
	return root


## Three pairs of prints in a line along the prop's x axis.
static func _tracks(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	for index: int in 5:
		var x: float = (index - 2) * prop.size.x / 5.0
		var side: float = prop.size.z * (0.5 if index % 2 == 0 else -0.5)
		var print_size := Vector3(prop.size.x * 0.1, prop.size.y, prop.size.z * 0.5)
		root.add_child(DroneShapes.box(print_size, Vector3(x, prop.size.y / 2.0, side), prop.color))
	return root


## A spine with ribs: the bones of something that died here.
static func _bones(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var thick: float = prop.size.y
	root.add_child(
		DroneShapes.box(Vector3(prop.size.x, thick, thick), Vector3(0, thick / 2.0, 0), _BONE)
	)
	for index: int in 4:
		var x: float = (index - 1.5) * prop.size.x * 0.2
		var rib := DroneShapes.box(
			Vector3(thick, thick * 2.0, prop.size.z), Vector3(x, thick, 0), _BONE
		)
		rib.rotation.x = 0.0
		root.add_child(rib)
	root.add_child(
		DroneShapes.blob(
			Vector3.ONE * thick * 3.0, Vector3(prop.size.x * 0.55, thick * 1.2, 0), _BONE
		)
	)
	return root


## A ring of dried grass and a few eggs.
static func _nest(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var bowl := Vector3(prop.size.x, prop.size.y * 0.5, prop.size.x)
	root.add_child(DroneShapes.blob(bowl, Vector3(0, prop.size.y * 0.2, 0), prop.color))
	for index: int in 3:
		var angle: float = TAU * index / 3.0
		var at := Vector3(sin(angle), 0.0, cos(angle)) * prop.size.x * 0.18
		at.y = prop.size.y * 0.55
		root.add_child(DroneShapes.blob(Vector3(0.22, 0.3, 0.22) * prop.size.x, at, _BONE))
	return root


## A four-legged body with a head, along the prop's x axis.
static func _animal(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var leg: float = prop.size.y * 0.45
	var body := Vector3(prop.size.x * 0.7, prop.size.y * 0.45, prop.size.z)
	root.add_child(DroneShapes.blob(body, Vector3(0, leg + body.y * 0.4, 0), prop.color))
	var head := Vector3(prop.size.x * 0.28, prop.size.y * 0.35, prop.size.z * 0.6)
	root.add_child(
		DroneShapes.blob(head, Vector3(prop.size.x * 0.42, prop.size.y * 0.85, 0), prop.color)
	)
	for x: float in [-0.25, 0.25]:
		for z: float in [-0.3, 0.3]:
			var foot := Vector3(prop.size.x * x, 0, prop.size.z * z)
			root.add_child(
				DroneShapes.box(
					Vector3(prop.size.z * 0.14, leg, prop.size.z * 0.14),
					foot + Vector3(0, leg / 2.0, 0),
					_SKIN
				)
			)
	return root
