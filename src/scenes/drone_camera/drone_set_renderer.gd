class_name DroneSetRenderer
extends RefCounted
## Turns a DroneSetSpec into nodes: the ground mesh, the Ring, the props, the sun, the sky and
## fog, the weather (DroneWeatherRenderer) and the Drone's
## camera. Flat-coloured primitives (SetKit) keep import time and memory small; the ground,
## rocks and the Ring wear CC0 textures (DroneGroundSurfaces). Props are built by kind in
## [method _prop_mesh]; a kind it does not know shows as a box.
## Bible: docs/content/act1-locations.md section 6 (way 1)

## The Ring's metal.
const RING_COLOUR: Color = Color("#6d747a")
## The Ring's glow (the event-horizon blue is kept for the open Gate, so this is dull).
const RING_GLYPH: Color = Color("#9a5b2f")
## The texture the Ring's metal wears (CC0, art/3d/textures/).
const RING_SURFACE: StringName = &"MetalPlates006"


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
	for prop: DronePropSpec in spec.props:
		root.add_child(_prop(prop))
	root.add_child(DroneOutlandMesh.build(spec))
	root.add_child(_sun(spec))
	var camera: Camera3D = _camera(spec)
	root.add_child(camera)
	DroneWeatherRenderer.add_to(root, spec, camera)
	return root


## The environment (sky, ambient light, fog) of [param spec].
static func environment_of(spec: DroneSetSpec) -> Environment:
	var environment := Environment.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = spec.sky_top
	sky_material.sky_horizon_color = spec.sky_horizon
	sky_material.ground_horizon_color = spec.sky_horizon
	sky_material.ground_bottom_color = spec.ground_color
	sky_material.sun_angle_max = 0.0 if spec.sun_energy <= 0.0 else 30.0
	var sky := Sky.new()
	sky.sky_material = sky_material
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
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.85
	return environment


static func _ring(spec: DroneSetSpec) -> Node3D:
	var root := Node3D.new()
	root.name = &"Ring"
	root.position = spec.ring_position
	root.rotation.y = spec.ring_yaw
	var torus := TorusMesh.new()
	torus.outer_radius = spec.ring_radius
	torus.inner_radius = spec.ring_radius * 0.82
	torus.rings = 32
	torus.ring_segments = 8
	torus.material = DroneGroundSurfaces.textured(RING_COLOUR, RING_SURFACE)
	var band := MeshInstance3D.new()
	band.mesh = torus
	band.position = Vector3(0, spec.ring_radius * 0.95, 0)
	band.rotation.x = PI / 2.0
	root.add_child(band)
	root.add_child(SetKit.box(Vector3(1.4, 0.5, 0.9), Vector3(0, 0.15, 0), RING_COLOUR))
	for index: int in 9:
		var angle: float = TAU * index / 9.0
		var glyph_at := Vector3(sin(angle), cos(angle), 0) * spec.ring_radius * 0.91
		glyph_at.y += spec.ring_radius * 0.95
		root.add_child(SetKit.box(Vector3(0.22, 0.22, 0.2), glyph_at, RING_GLYPH, true))
	return root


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
		built = DroneSetPieceMeshes.build(prop)
	if built == null:
		built = SetKit.box(prop.size, Vector3(0, prop.size.y / 2.0, 0), prop.color)
	return built
