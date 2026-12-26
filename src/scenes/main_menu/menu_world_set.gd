class_name MenuWorldSet
extends RefCounted
## A visited world as the main menu shows it: the Drone's set of it ([DroneSetBuilder]) at dusk,
## with nobody there, our own open Ring in place of the photo's plain one, and a low camera that
## keeps the Ring on the right and the land dark behind the menu's words on the left.
## Bible: docs/bible/art-and-audio.md#ui-and-typography

## The night the sky and the air sink toward, and the dusk along the horizon.
const NIGHT: Color = Color("#0a0c20")
const DUSK: Color = Color("#6a3a3c")
const LATE_SUN: Color = Color("#ff9a5c")
## The most light (0 to 1) left in the horizon and the air: the words must read over them.
const MOST_LIGHT: float = 0.34
## The camera: distance from the Ring and height over the ground (metres), field of view, and
## how far it looks to the left of the Ring (radians).
const DISTANCE: float = 13.0
const EYE: float = 1.8
const FOV: float = 46.0
const ASIDE: float = 0.29
## Props nearer than this to the line of sight go (metres), except round the Ring itself.
const CLEAR: float = 2.6
const RING_SITE: float = 5.0
## Prop kinds that are people: none stand on the menu.
const PEOPLE: Array[StringName] = [&"guard"]


## The dusk set of [param facts], ready for [method build].
static func spec_of(facts: WorldFacts) -> DroneSetSpec:
	var spec: DroneSetSpec = ground_view(facts)
	_darken(spec)
	return spec


## The set of [param facts] by its own light, with nobody there, seen from the ground (also
## what stands behind a caller on that world, PlaceBackdrop).
static func ground_view(facts: WorldFacts) -> DroneSetSpec:
	var spec: DroneSetSpec = DroneSetBuilder.build(facts)
	_place_camera(spec)
	_clear_view(spec)
	return spec


## Loads what [method build] would stop for the first time, our Ring and the models of
## [param spec]'s props, one a frame of [param tree].
static func load_ahead(spec: DroneSetSpec, tree: SceneTree) -> void:
	Ring3DBuild.shared()
	await tree.process_frame
	var seen: Dictionary[StringName, bool] = {}
	for prop: DronePropSpec in spec.props:
		var model: StringName = DroneModels.model_of(prop)
		if model.is_empty() or seen.has(model):
			continue
		seen[model] = true
		var node: Node3D = DroneModels.instance(model)
		if node != null:
			node.free()
		await tree.process_frame


## The nodes of [param spec]: the set with its Camera and, as "Ring3D", our Ring.
static func build(spec: DroneSetSpec) -> Node3D:
	var root: Node3D = DroneSetRenderer.build(spec)
	var air := root.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment
	# The Drone's air is thick close by; here the Ring must stay clear and the land far off fade.
	air.environment.fog_depth_curve = 1.0
	air.environment.glow_enabled = true
	air.environment.glow_intensity = 0.7
	air.environment.glow_bloom = 0.04
	air.environment.glow_hdr_threshold = 0.9
	air.environment.tonemap_exposure = 1.15
	air.environment.adjustment_enabled = true
	air.environment.adjustment_contrast = 1.18
	var sky := air.environment.sky.sky_material as ShaderMaterial
	sky.set_shader_parameter(&"stars", 1.0 - spec.cloud_cover)
	var plain: Node = root.get_node(^"Ring")
	root.remove_child(plain)
	plain.free()
	var ring := Ring3D.new()
	ring.scale = Vector3.ONE * (spec.ring_radius / RingMesh.R_OUT)
	ring.position = _ring_centre(spec)
	ring.rotation.y = DroneScatter.toward_camera(spec) - 0.12
	root.add_child(ring)
	return root


## Perceived light of [param color], 0 to 1.
static func light_of(color: Color) -> float:
	return color.r * 0.299 + color.g * 0.587 + color.b * 0.114


## [param color] with no more light than [param most], its hue kept.
static func at_most(color: Color, most: float) -> Color:
	var light: float = light_of(color)
	if light <= most:
		return color
	var share: float = most / light
	return Color(color.r * share, color.g * share, color.b * share, color.a)


static func _ring_centre(spec: DroneSetSpec) -> Vector3:
	return spec.ring_position + Vector3(0, spec.ring_radius * 0.9, 0)


## Low over the ground on the Drone's side of the Ring, looking past the Ring's left.
static func _place_camera(spec: DroneSetSpec) -> void:
	var angle: float = DroneScatter.toward_camera(spec)
	var eye: Vector3 = DroneScatter.around_ring(spec, angle, DISTANCE)
	eye.y = maxf(eye.y, spec.ring_position.y - 1.0) + EYE
	var look: Vector3 = (_ring_centre(spec) + Vector3(0, 0.5, 0)) - eye
	spec.camera_position = eye
	spec.camera_target = eye + look.rotated(Vector3.UP, ASIDE)
	spec.camera_fov = FOV


## Takes out the people, and what stands between the camera and the Ring.
static func _clear_view(spec: DroneSetSpec) -> void:
	var eye := Vector2(spec.camera_position.x, spec.camera_position.z)
	var ring := Vector2(spec.ring_position.x, spec.ring_position.z)
	var kept: Array[DronePropSpec] = []
	for prop: DronePropSpec in spec.props:
		if PEOPLE.has(prop.kind):
			continue
		var at := Vector2(prop.position.x, prop.position.z)
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(at, eye, ring)
		var blocks: bool = at.distance_to(near) < CLEAR + prop.size.x * 0.5
		if blocks and at.distance_to(ring) > RING_SITE:
			continue
		kept.append(prop)
	spec.props = kept


## Dusk: the last warm light low on the horizon, the rest of the sky near night.
static func _darken(spec: DroneSetSpec) -> void:
	spec.sky_top = at_most(spec.sky_top.lerp(NIGHT, 0.7), 0.14)
	spec.sky_horizon = at_most(spec.sky_horizon.lerp(DUSK, 0.35), MOST_LIGHT)
	spec.fog_color = at_most(spec.fog_color.lerp(DUSK, 0.35), MOST_LIGHT)
	spec.cloud_color = at_most(spec.cloud_color.lerp(DUSK, 0.3), MOST_LIGHT)
	spec.sun_color = spec.sun_color.lerp(LATE_SUN, 0.6)
	spec.sun_energy = minf(spec.sun_energy, 1.0) * 0.4
	spec.ambient_color = spec.ambient_color.lerp(Color("#8088c0"), 0.4)
	spec.ambient_energy *= 0.45
	# Heat shimmer bends the picture from what stands behind, which would hide the horizon.
	spec.shimmer = 0.0
