class_name DroneSetRenderer
extends RefCounted
## Turns a DroneSetSpec into nodes: the ground mesh, the Ring, the props, the sun, the sky and
## fog, and the Drone's camera. Flat-coloured primitives (SetKit) keep import time and memory
## small; the CC0 kits in art/3d/ are for props later cards place. Props are built by kind in
## [method _prop_mesh]; a kind it does not know shows as a box.
## Bible: docs/content/act1-locations.md section 6 (way 1)

## The Ring's metal.
const RING_COLOUR: Color = Color("#6d747a")
## The Ring's glow (the event-horizon blue is kept for the open Gate, so this is dull).
const RING_GLYPH: Color = Color("#9a5b2f")


## Returns the root node of the set of [param spec]: ground, Ring, props, light and camera
## (a child named "Camera"), with the world environment.
static func build(spec: DroneSetSpec) -> Node3D:
	var root := Node3D.new()
	root.name = &"DroneSet"
	var environment := WorldEnvironment.new()
	environment.environment = environment_of(spec)
	root.add_child(environment)
	root.add_child(_ground(spec))
	root.add_child(_ring(spec))
	for prop: DronePropSpec in spec.props:
		root.add_child(_prop(prop))
	root.add_child(_sun(spec))
	root.add_child(_camera(spec))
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
	environment.fog_density = spec.fog_density
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	return environment


static func _ground(spec: DroneSetSpec) -> MeshInstance3D:
	var cells: int = spec.ground_cells
	var step: float = spec.ground_size / cells
	var origin: float = -spec.ground_size / 2.0
	var vertices := PackedVector3Array()
	for row: int in cells + 1:
		for column: int in cells + 1:
			var x: float = origin + column * step
			var z: float = origin + row * step
			vertices.append(Vector3(x, spec.ground_height(x, z), z))
	var indices := PackedInt32Array()
	for row: int in cells:
		for column: int in cells:
			var first: int = row * (cells + 1) + column
			var next: int = first + cells + 1
			indices.append_array([first, first + 1, next, first + 1, next + 1, next])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var smooth := SurfaceTool.new()
	smooth.create_from(mesh, 0)
	smooth.generate_normals()
	var node := MeshInstance3D.new()
	node.name = &"Ground"
	node.mesh = smooth.commit()
	node.material_override = SetKit.material(spec.ground_color)
	return node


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
	torus.material = SetKit.material(RING_COLOUR)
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
	camera.far = 400.0
	camera.look_at_from_position(spec.camera_position, spec.camera_target, Vector3.UP)
	return camera


static func _prop(prop: DronePropSpec) -> MeshInstance3D:
	var node: MeshInstance3D = _prop_mesh(prop)
	node.name = prop.kind
	node.position = prop.position
	node.rotation.y = prop.yaw
	return node


## One mesh node for [param prop]; later layers add kinds here.
static func _prop_mesh(prop: DronePropSpec) -> MeshInstance3D:
	return SetKit.box(prop.size, Vector3(0, prop.size.y / 2.0, 0), prop.color)
