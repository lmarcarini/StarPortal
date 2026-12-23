class_name DroneMotionMesh
extends RefCounted
## Draws DroneSetSpec.movers: a flock is one MultiMesh of two-winged birds that its shader flies
## in a wide circle (drone_birds.gdshader); a sheet is one upright quad facing the Ring whose
## shader blows noise along it (drone_drift.gdshader). Nothing here runs a script each frame.
## Bible: docs/content/act1-locations.md section 6 (way 1, things that move)

const _BIRDS: String = "res://src/scenes/drone_camera/drone_birds.gdshader"
const _DRIFT: String = "res://src/scenes/drone_camera/drone_drift.gdshader"
## Radius of a flock's circle (m), and how far its birds spread.
const CIRCLE: float = 42.0
const SPREAD: Vector3 = Vector3(13.0, 5.0, 13.0)
## How solid each kind of sheet is.
const SOLID: Dictionary[StringName, float] = {
	DroneMotionLayer.DUST: 0.5,
	DroneMotionLayer.SNOW: 0.5,
	DroneMotionLayer.MIST: 0.55,
	DroneMotionLayer.RAIN: 0.4,
}


## Returns the node of everything that moves far off in [param spec].
static func build(spec: DroneSetSpec) -> Node3D:
	var root := Node3D.new()
	root.name = &"Motion"
	for mover: DroneMoverSpec in spec.movers:
		if mover.kind == DroneMotionLayer.BIRDS:
			root.add_child(_flock(mover))
		else:
			root.add_child(_sheet(mover, spec))
	return root


static func _flock(mover: DroneMoverSpec) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = _bird(mover.size)
	many.instance_count = mover.count
	for index: int in mover.count:
		var spot: float = mover.phase + index
		var offset := Vector3(_mixed(spot, 1), _mixed(spot, 2), _mixed(spot, 3)) - Vector3.ONE * 0.5
		many.set_instance_transform(index, Transform3D(Basis.IDENTITY, offset * 2.0 * SPREAD))
		many.set_instance_custom_data(index, Color(_mixed(spot, 4), _mixed(spot, 5), 0.0, 0.0))
	var material := ShaderMaterial.new()
	material.shader = DroneAssets.shader(_BIRDS)
	material.set_shader_parameter(&"tint", mover.color)
	material.set_shader_parameter(&"circle", CIRCLE)
	material.set_shader_parameter(&"phase", mover.phase)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.position = mover.position
	var reach: Vector3 = Vector3(CIRCLE, 4.0, CIRCLE) + SPREAD * 1.5
	node.custom_aabb = AABB(-reach, reach * 2.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta(DroneThermal.WARM, DroneThermal.heat_of_kind(mover.kind))
	return node


## A bird: two swept wings meeting at the body; UV.x is how far out on a wing a corner is.
static func _bird(size: Vector2) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	for side: float in [-1.0, 1.0]:
		vertices.append_array(
			[
				Vector3(0, 0, -size.y * 0.5),
				Vector3(side * size.x * 0.5, 0, size.y * 0.15),
				Vector3(0, 0, size.y * 0.5)
			]
		)
		uvs.append_array([Vector2.ZERO, Vector2.ONE, Vector2.ZERO])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _sheet(mover: DroneMoverSpec, spec: DroneSetSpec) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = mover.size
	var material := ShaderMaterial.new()
	material.shader = DroneAssets.shader(_DRIFT)
	material.set_shader_parameter(&"tint", mover.color)
	material.set_shader_parameter(&"solid", SOLID[mover.kind])
	material.set_shader_parameter(&"size", mover.size)
	material.set_shader_parameter(&"phase", mover.phase)
	material.set_shader_parameter(&"falls", mover.kind == DroneMotionLayer.RAIN)
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = material
	node.position = mover.position + Vector3(0, mover.size.y * 0.42, 0)
	node.position.y += DroneFarGround.height(spec, mover.position.x, mover.position.z)
	node.rotation.y = atan2(-mover.position.x, -mover.position.z)
	var along: float = spec.wind.dot(Vector2(cos(node.rotation.y), -sin(node.rotation.y)))
	material.set_shader_parameter(&"speed", along)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta(DroneThermal.UNSEEN, true)
	return node


static func _mixed(spot: float, salt: int) -> float:
	return DroneHorizonRules.noise(Vector2(roundf(spot * 7.0), salt), 91)
