class_name DroneWeatherRenderer
extends RefCounted
## Turns the weather of a DroneSetSpec into nodes: falling snow, rain or blown dust (particles
## around the Drone), a cloud deck, heat shimmer over the camera and the giant planet of a moon.
## Bible: docs/content/act1-locations.md section 6 (way 1, weather)

const _CLOUD_SHADER: String = "res://src/scenes/drone_camera/drone_cloud.gdshader"
const _SHIMMER_SHADER: String = "res://src/scenes/drone_camera/drone_shimmer.gdshader"
## Height of the cloud deck over the ground, and its side length, in metres.
const _CLOUD_HEIGHT: float = 70.0
const _CLOUD_SIZE: float = 1600.0
## Distance of the giant planet from the camera.
const _PLANET_DISTANCE: float = 300.0
## Half the side of the box the drops start in, around the Drone.
const _SPAN: float = 12.0
## Fall (or blow) speed in metres per second, per DroneSetSpec.Precip.
const _FALL_SPEED: Dictionary[int, float] = {
	DroneSetSpec.Precip.SNOW: 1.6,
	DroneSetSpec.Precip.RAIN: 16.0,
	DroneSetSpec.Precip.DUST: 9.0,
}
## Particles at full strength.
const _PARTICLES: int = 1200


## Adds the weather nodes of [param spec] to [param root]; [param camera] carries the shimmer.
static func add_to(root: Node3D, spec: DroneSetSpec, camera: Camera3D) -> void:
	if spec.precip != DroneSetSpec.Precip.NONE:
		root.add_child(_precipitation(spec))
	if spec.cloud_cover > 0.0:
		root.add_child(_clouds(spec))
	if spec.shimmer > 0.0:
		camera.add_child(_shimmer(spec))
	if spec.sky_body_size > 0.0:
		root.add_child(_planet(spec))


static func _precipitation(spec: DroneSetSpec) -> GPUParticles3D:
	var is_dust: bool = spec.precip == DroneSetSpec.Precip.DUST
	var fall: float = _FALL_SPEED[spec.precip]
	var particles := GPUParticles3D.new()
	particles.name = &"Precipitation"
	particles.process_material = _process_material(spec.precip, fall)
	particles.draw_pass_1 = _drop_mesh(spec.precip)
	particles.amount = maxi(int(_PARTICLES * spec.precip_amount), 60)
	particles.lifetime = 3.0 if is_dust else 24.0 / fall
	particles.preprocess = particles.lifetime
	particles.use_fixed_seed = true
	particles.seed = spec.seed_value & 0x7fffffff
	particles.visibility_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
	var ahead: Vector3 = (spec.camera_target - spec.camera_position).normalized()
	if is_dust:
		particles.position = spec.camera_position + Vector3(-_SPAN, 0.5, 0)
	else:
		particles.position = spec.camera_position + ahead * _SPAN * 0.6 + Vector3(0, 7.0, 0)
	return particles


static func _process_material(kind: DroneSetSpec.Precip, fall: float) -> ParticleProcessMaterial:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(_SPAN, 0.5, _SPAN)
	process.direction = Vector3.DOWN
	process.spread = 4.0
	process.initial_velocity_min = fall * 0.9
	process.initial_velocity_max = fall * 1.1
	process.gravity = Vector3.ZERO
	if kind == DroneSetSpec.Precip.RAIN:
		process.direction = Vector3(0.12, -1, 0)
	elif kind == DroneSetSpec.Precip.SNOW:
		process.spread = 25.0
	else:
		process.direction = Vector3(1, 0.05, 0.3)
		process.spread = 12.0
		process.emission_box_extents = Vector3(_SPAN, 2.5, _SPAN)
	return process


static func _drop_mesh(kind: DroneSetSpec.Precip) -> BoxMesh:
	var mesh := BoxMesh.new()
	var colour := Color(0.72, 0.58, 0.38, 0.5)
	if kind == DroneSetSpec.Precip.RAIN:
		mesh.size = Vector3(0.015, 0.7, 0.015)
		colour = Color(0.7, 0.75, 0.85, 0.5)
	elif kind == DroneSetSpec.Precip.SNOW:
		mesh.size = Vector3(0.07, 0.07, 0.07)
		colour = Color(1, 1, 1, 0.9)
	else:
		mesh.size = Vector3(0.1, 0.02, 0.1)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = colour
	mesh.material = material
	return mesh


static func _clouds(spec: DroneSetSpec) -> MeshInstance3D:
	var quad := PlaneMesh.new()
	quad.size = Vector2(_CLOUD_SIZE, _CLOUD_SIZE)
	var material := ShaderMaterial.new()
	material.shader = DroneAssets.shader(_CLOUD_SHADER)
	material.set_shader_parameter(&"cloud_color", spec.cloud_color)
	material.set_shader_parameter(&"cover", spec.cloud_cover)
	material.set_shader_parameter(&"seed_offset", spec.relief_offset)
	material.set_shader_parameter(&"wind", spec.wind)
	quad.material = material
	var node := MeshInstance3D.new()
	node.name = &"Clouds"
	node.mesh = quad
	node.position = Vector3(spec.camera_position.x, spec.camera_position.y + _CLOUD_HEIGHT, 0)
	node.position.z = spec.camera_position.z
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _shimmer(spec: DroneSetSpec) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 1.5)
	var material := ShaderMaterial.new()
	material.shader = DroneAssets.shader(_SHIMMER_SHADER)
	material.set_shader_parameter(&"strength", 0.0009 * spec.shimmer)
	quad.material = material
	var node := MeshInstance3D.new()
	node.name = &"Shimmer"
	node.mesh = quad
	node.position = Vector3(0, 0, -0.5)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _planet(spec: DroneSetSpec) -> MeshInstance3D:
	var forward: Vector3 = spec.camera_target - spec.camera_position
	forward.y = 0.0
	forward = forward.normalized().rotated(Vector3.UP, spec.sky_body_yaw)
	var lift: float = spec.sky_body_height
	var direction := Vector3(forward.x * cos(lift), sin(lift), forward.z * cos(lift))
	var sphere := SphereMesh.new()
	var radius: float = (
		spec.sky_body_size * _PLANET_DISTANCE * tan(deg_to_rad(spec.camera_fov / 2.0))
	)
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.material = SetKit.material(spec.sky_body_color, true)
	var node := MeshInstance3D.new()
	node.name = &"SkyBody"
	node.mesh = sphere
	node.position = spec.camera_position + direction * _PLANET_DISTANCE
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
