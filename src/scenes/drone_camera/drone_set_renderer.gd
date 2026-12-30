class_name DroneSetRenderer
extends RefCounted
## Turns a DroneSetSpec into nodes: the ground mesh, the Ring, the props, the sun, the sky and
## fog, the weather (DroneWeatherRenderer) and the Drone's camera. Flat-coloured primitives
## (SetKit) keep import time and memory small; the ground and rocks wear CC0 textures
## (DroneGroundSurfaces), and the Ring is the base's own model. Props are built by kind in
## [method _prop_mesh]; a kind it does not know shows as a box.
## Bible: docs/content/act1-locations.md section 6 (way 1)

## Height of the Ring's centre over its foot, in Ring radii: its lowest edge sinks into the ground.
const RING_CENTRE: float = 0.95
## The Ring's builder ([Ring3DBuild]), loaded when a Ring is built: it needs the autoloads, which
## the photo tools (tools/horizon) do not have yet when this script loads.
const _RING_BUILDER: String = "res://src/scenes/stations/ring/ring_3d_build.gd"

## Props that only mark the DroneWaterBody that DroneWaterMesh draws.
const _WATER_MARKS: Array[StringName] = [&"sea", &"lake", &"river"]
const _SKY_SHADER: String = "res://src/scenes/drone_camera/drone_sky.gdshader"


## Returns the root node of the set of [param spec]: ground, Ring, props, light and camera
## (a child named "Camera"), with the world environment.
static func build(spec: DroneSetSpec) -> Node3D:
	var root := Node3D.new()
	root.name = &"DroneSet"
	var environment := WorldEnvironment.new()
	environment.environment = environment_of(spec)
	root.add_child(environment)
	var ground: MeshInstance3D = DroneGroundMesh.build(spec)
	root.add_child(ground)
	var horizon: Node3D = DroneHorizonMesh.build(spec)
	if horizon != null:
		root.add_child(horizon)
		horizon.get_node(^"FarGround").set_meta(DroneThermal.HEAT_LIKE, ground)
	root.add_child(_ring(spec))
	if spec.water != null:
		root.add_child(DroneWaterMesh.build(spec))
	for prop: DronePropSpec in spec.props:
		if spec.water != null and _WATER_MARKS.has(prop.kind):
			continue
		root.add_child(_prop(prop))
	root.add_child(DroneOutlandMesh.build(spec))
	root.add_child(DroneMotionMesh.build(spec))
	root.add_child(_sun(spec))
	var camera: Camera3D = _camera(spec)
	root.add_child(camera)
	DroneWeatherRenderer.add_to(root, spec, camera)
	return root


## The environment (sky, ambient light, fog) of [param spec].
static func environment_of(spec: DroneSetSpec) -> Environment:
	var environment := Environment.new()
	var sky := Sky.new()
	sky.sky_material = _sky_of(spec)
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = spec.ambient_color
	environment.ambient_light_energy = spec.ambient_energy
	environment.fog_enabled = spec.fog_density > 0.0
	environment.fog_light_color = spec.fog_color
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_density = DroneAirRules.most(spec.fog_density)
	environment.fog_depth_begin = 0.0
	environment.fog_depth_end = DroneAirRules.reach(spec.fog_density)
	environment.fog_depth_curve = DroneAirRules.curve(spec.fog_density)
	environment.fog_sky_affect = DroneAirRules.sky_fade(spec.fog_density)
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.85
	return environment


## The sky (drone_sky.gdshader). Its horizon is the colour the land fades into, so the two meet.
static func _sky_of(spec: DroneSetSpec) -> ShaderMaterial:
	var has_air: bool = spec.fog_density > 0.0
	var material := ShaderMaterial.new()
	material.shader = DroneAssets.shader(_SKY_SHADER)
	material.set_shader_parameter(&"top_colour", spec.sky_top)
	material.set_shader_parameter(
		&"horizon_colour", spec.fog_color if has_air else spec.sky_horizon
	)
	material.set_shader_parameter(&"cloud_colour", spec.cloud_color)
	material.set_shader_parameter(&"sun_colour", spec.sun_color)
	material.set_shader_parameter(&"to_sun", -spec.sun_direction)
	material.set_shader_parameter(&"sun_strength", minf(spec.sun_energy, 1.0))
	material.set_shader_parameter(
		&"banks", clampf(0.35 + spec.cloud_cover * 0.6, 0.0, 0.9) if spec.cloud_cover > 0.0 else 0.0
	)
	material.set_shader_parameter(&"stars", 0.0 if has_air else 1.0)
	material.set_shader_parameter(&"seed_offset", spec.relief_offset.x)
	return material


## The base's own Ring model (Ring3DBuild.shared), its clamps shut, with its glyph band as wide as
## the spec's Ring. Open, it holds the wormhole (DronePortal) and its lamps are lit.
static func _ring(spec: DroneSetSpec) -> Node3D:
	var root := Node3D.new()
	root.name = &"Ring"
	root.position = spec.ring_position
	root.rotation.y = spec.ring_yaw
	var ring := MeshInstance3D.new()
	ring.name = &"Model"
	var builder := load(_RING_BUILDER) as GDScript
	var model: ArrayMesh = builder.call(&"shared")
	ring.mesh = model
	ring.position = Vector3(0, spec.ring_radius * RING_CENTRE, 0)
	ring.scale = Vector3.ONE * (spec.ring_radius / RingMesh.R_OUT)
	root.add_child(ring)
	if spec.ring_open:
		_light_lamps(ring, builder)
		ring.add_child(DronePortal.new(spec.sun_energy))
	return root


static func _light_lamps(ring: MeshInstance3D, builder: GDScript) -> void:
	var dark: Material = builder.get(&"lamp_off")
	var lit: Material = builder.get(&"lamp_on")
	for surface: int in ring.mesh.get_surface_count():
		if ring.mesh.surface_get_material(surface) == dark:
			ring.set_surface_override_material(surface, lit)


static func _sun(spec: DroneSetSpec) -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.name = &"Sun"
	light.light_color = spec.sun_color
	light.light_energy = spec.sun_energy
	light.visible = spec.sun_energy > 0.0
	light.shadow_enabled = spec.sun_energy > 0.0
	light.directional_shadow_max_distance = 40.0
	if spec.sun_direction.length() > 0.0:
		light.look_at_from_position(Vector3.ZERO, spec.sun_direction, Vector3.UP)
	return light


static func _camera(spec: DroneSetSpec) -> Camera3D:
	var camera := Camera3D.new()
	camera.name = &"Camera"
	camera.fov = spec.camera_fov
	camera.far = 2600.0
	camera.look_at_from_position(spec.camera_position, spec.camera_target, Vector3.UP)
	return camera


static func _prop(prop: DronePropSpec) -> Node3D:
	var node: Node3D = DroneThermal.build_hidden(prop)
	if node == null:
		node = _prop_mesh(prop)
	if DroneThermal.is_warm(prop.kind):
		node.set_meta(DroneThermal.WARM, DroneThermal.heat_of_kind(prop.kind))
	node.name = prop.kind
	node.position = prop.position
	node.rotation.y = prop.yaw
	return node


## One node for [param prop], from its kit model (DroneModels), the nature meshes, then the site
## meshes, then the set pieces' (DroneSetPieceMeshes); a kind none knows shows as a box.
static func _prop_mesh(prop: DronePropSpec) -> Node3D:
	var built: Node3D = DroneModels.build(prop)
	if built == null:
		built = DroneNatureMeshes.build(prop)
	if built == null:
		built = DroneSiteMeshes.build(prop)
	if built == null:
		built = DroneHazardMeshes.build(prop)
	if built == null:
		built = DroneSetPieceMeshes.build(prop)
	if built == null:
		built = SetKit.box(prop.size, Vector3(0, prop.size.y / 2.0, 0), prop.color)
	return built
