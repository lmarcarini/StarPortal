class_name DroneWaterMesh
extends RefCounted
## Draws a DroneWaterBody: one flat surface a little wider than the water, whose edge the ground
## hides (DroneWaterBody.carve), with moving ripples (drone_water.gdshader).
## Bible: docs/content/act1-locations.md section 6 (way 1, paths and water)

const _SHADER: String = "res://src/scenes/drone_camera/drone_water.gdshader"
## How far the surface goes on under the bank (m), and how far a sea goes out and to the sides.
const OVERLAP: float = 3.0
const SEA_REACH: float = 2500.0
const LAKE_SIDES: int = 48
## Length of one piece of a river (m).
const RIVER_STEP: float = 8.0


## Returns the node of the water of [param spec] (null when it has none).
static func build(spec: DroneSetSpec) -> MeshInstance3D:
	var water: DroneWaterBody = spec.water
	if water == null:
		return null
	var vertices: PackedVector3Array = _outline(water)
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	normals.fill(Vector3.UP)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = DroneAssets.shader(_SHADER)
	material.set_shader_parameter(&"tint", water.color)
	material.set_shader_parameter(&"sky", spec.sky_horizon)
	material.set_shader_parameter(&"ice", water.ice)
	material.set_shader_parameter(&"wind", spec.wind)
	var node := MeshInstance3D.new()
	node.name = &"Water"
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _outline(water: DroneWaterBody) -> PackedVector3Array:
	match water.kind:
		DroneWaterBody.Kind.RIVER:
			return _river(water)
		DroneWaterBody.Kind.LAKE:
			return _lake(water)
	return _sea(water)


## A sheet from behind the deepest bay out past the horizon.
static func _sea(water: DroneWaterBody) -> PackedVector3Array:
	var out := Vector2.from_angle(water.toward)
	var side: Vector2 = out.orthogonal() * SEA_REACH
	var found := PackedVector3Array()
	var steps: int = 100
	for index: int in steps:
		var near: Array[Vector2] = []
		for end: int in [index, index + 1]:
			var share: float = 2.0 * end / steps - 1.0
			var aside: Vector2 = side * signf(share) * pow(absf(share), 2.0)
			near.append(aside + out * (water.shore - _behind(water, aside)))
		_triangle(found, water.level, [near[0], near[1], near[1] + out * SEA_REACH * 0.3])
		_triangle(
			found, water.level, [near[0], near[1] + out * SEA_REACH * 0.3, near[0] + out * 750.0]
		)
		var far: Vector2 = out * (SEA_REACH - 750.0)
		_triangle(found, water.level, [near[0] + out * 750.0, near[1] + out * 750.0, near[1] + far])
		_triangle(found, water.level, [near[0] + out * 750.0, near[1] + far, near[0] + far])
	return found


## How far behind the straight shore the water's edge lies at [param aside], with the overlap.
static func _behind(water: DroneWaterBody, aside: Vector2) -> float:
	var out := Vector2.from_angle(water.toward)
	return water.edge(aside + out * water.shore) + OVERLAP


static func _lake(water: DroneWaterBody) -> PackedVector3Array:
	var out := Vector2.from_angle(water.toward)
	var side: Vector2 = out.orthogonal()
	var half: float = DroneWaterBody.LAKE_LENGTH * 0.5
	var middle: Vector2 = out * (water.shore + half)
	var found := PackedVector3Array()
	for index: int in LAKE_SIDES:
		var ends: Array[Vector2] = [middle]
		for corner: int in 2:
			var angle: float = TAU * (index + corner) / LAKE_SIDES
			var reach := Vector2(
				cos(angle) * (half + OVERLAP * 2.0),
				sin(angle) * (DroneWaterBody.LAKE_HALF_BREADTH + OVERLAP * 2.0)
			)
			ends.append(middle + out * reach.x + side * reach.y)
		_triangle(found, water.level, ends)
	return found


static func _river(water: DroneWaterBody) -> PackedVector3Array:
	var course: DroneCourse = water.course
	var found := PackedVector3Array()
	var along: float = course.from
	while along < course.to:
		var corners: Array[Vector2] = []
		for at: float in [along, along + RIVER_STEP]:
			var middle: Vector2 = course.point(at)
			var ahead: Vector2 = (course.point(at + 0.5) - course.point(at - 0.5)).normalized()
			var half: float = course.half_width + course.widen * absf(at) + OVERLAP * 0.5
			corners.append(middle + ahead.orthogonal() * half)
			corners.append(middle - ahead.orthogonal() * half)
		_triangle(found, water.level, [corners[0], corners[1], corners[2]])
		_triangle(found, water.level, [corners[1], corners[3], corners[2]])
		along += RIVER_STEP
	return found


## Adds the triangle [param corners] at [param level] to [param found].
static func _triangle(found: PackedVector3Array, level: float, corners: Array[Vector2]) -> void:
	for corner: Vector2 in corners:
		found.append(Vector3(corner.x, level, corner.y))
