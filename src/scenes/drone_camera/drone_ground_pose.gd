class_name DroneGroundPose
extends RefCounted
## The camera angles of a team's ground photos: the same set as the Drone's (DroneSetBuilder),
## seen from a person's height from another side of the Ring. One photo per trip (a turn round
## the Ring from the Drone's side, 7 to 12 metres off) and a landmark close-up (the carved
## stone, wall or column when the set has any, else the Ring close by). The pose is drawn only
## from the world's seed and the trip's index, so a photo is drawn again rather than stored: the
## trip page keeps just the index. Pure; touches no Node.
## Bible: docs/content/act1-locations.md section 6 (ground photos)

## Height of a person's eyes.
const EYE_HEIGHT: float = 1.7
## Field of view of a hand camera.
const FOV: float = 66.0
## Candidate poses tried before the last one is kept.
const TRIES: int = 10
## The least and most a trip photo turns from the Drone's side (radians).
const MIN_TURN: float = 0.45
const MAX_TURN: float = 1.2
## Props a person on the ground cannot see past.
const _BLOCKERS: Array[StringName] = [
	&"tree",
	&"fungus",
	&"shrub",
	&"rock",
	&"ruin_wall",
	&"ruin_column",
	&"stone_block",
	&"carved_slab",
	&"nest",
	&"animal",
	&"ice_arch",
	&"dome",
	&"ledge",
	&"sill_slab",
	&"shrine_figure",
	&"lantern_platform",
	&"stone_heap",
	&"hedge",
]
## What a landmark close-up looks at, best first.
const _LANDMARKS: Array[StringName] = [
	&"sill_slab", &"shrine_figure", &"carved_slab", &"ruin_wall", &"ruin_column"
]


## The set of [param facts] with the camera of trip photo [param index].
static func trip(facts: WorldFacts, index: int) -> DroneSetSpec:
	var spec: DroneSetSpec = DroneSetBuilder.build(facts)
	aim_trip(spec, index)
	return spec


## The set of [param facts] with the camera of the landmark close-up of trip [param index].
static func landmark(facts: WorldFacts, index: int) -> DroneSetSpec:
	var spec: DroneSetSpec = DroneSetBuilder.build(facts)
	aim_landmark(spec, index)
	return spec


## Moves [param spec]'s camera to trip photo [param index]: eye height, a turn round the Ring.
static func aim_trip(spec: DroneSetSpec, index: int) -> void:
	var rng: RandomNumberGenerator = _rng(spec, "trip", index)
	var base: float = DroneScatter.toward_camera(spec)
	var target: Vector3 = ring_target(spec)
	var eye: Vector3 = Vector3.ZERO
	var limits: Vector2 = _turn_limits(spec)
	var reach: float = _reach(spec)
	for _try: int in TRIES:
		var turn: float = rng.randf_range(limits.x, limits.y) * (1.0 if rng.randf() < 0.5 else -1.0)
		eye = _eye(spec, spec.ring_position, base + turn, rng.randf_range(7.5, 12.0) * reach)
		if is_open(spec, eye, target, 3.0):
			break
	_place(spec, eye, target)


## Moves [param spec]'s camera to the landmark close-up of trip [param index].
static func aim_landmark(spec: DroneSetSpec, index: int) -> void:
	var rng: RandomNumberGenerator = _rng(spec, "land", index)
	var found: DronePropSpec = landmark_prop(spec)
	var at: Vector3 = spec.ring_position
	var target: Vector3 = ring_target(spec)
	var distance: float = spec.ring_radius * 2.0 + 1.5
	if found != null:
		at = found.position
		target = at + Vector3(0, found.size.y * 0.5, 0)
		distance = maxf(found.size.x, found.size.y) * 1.2 + 2.5
	var eye: Vector3 = Vector3.ZERO
	for _try: int in TRIES:
		var angle: float = rng.randf_range(0.0, TAU)
		eye = _eye(spec, at, angle, distance * rng.randf_range(0.9, 1.2))
		if is_open(spec, eye, target, 0.0, found):
			break
	_place(spec, eye, target)


## The prop a close-up looks at (see _LANDMARKS); null when the set has none.
static func landmark_prop(spec: DroneSetSpec) -> DronePropSpec:
	for kind: StringName in _LANDMARKS:
		for prop: DronePropSpec in spec.props:
			if prop.kind == kind:
				return prop
	return null


## Where the Ring is looked at: the middle of its band.
static func ring_target(spec: DroneSetSpec) -> Vector3:
	return spec.ring_position + Vector3(0, spec.ring_radius * 0.9, 0)


## True when a camera at [param eye] sees [param target] with nothing in the way: no blocking
## prop within its own radius of the line of sight (props within [param ignore] metres of the
## target are the subject, not in the way; nor is [param subject] itself), and the eye is not
## inside one.
static func is_open(
	spec: DroneSetSpec, eye: Vector3, target: Vector3, ignore: float, subject: DronePropSpec = null
) -> bool:
	var from := Vector2(eye.x, eye.z)
	var to := Vector2(target.x, target.z)
	for prop: DronePropSpec in spec.props:
		if prop == subject or not prop.kind in _BLOCKERS:
			continue
		var flat := Vector2(prop.position.x, prop.position.z)
		var radius: float = maxf(prop.size.x, prop.size.z) * 0.5 + 0.6
		if flat.distance_to(from) < radius:
			return false
		if flat.distance_to(to) < ignore:
			continue
		if flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, from, to)) < radius:
			return false
	return true


## The least and most a trip photo turns: narrower where the Ring sits in an ice arch, which is
## open on the Drone's side only.
static func _turn_limits(spec: DroneSetSpec) -> Vector2:
	for prop: DronePropSpec in spec.props:
		if prop.kind == &"ice_arch":
			return Vector2(0.2, 0.55)
	return Vector2(MIN_TURN, MAX_TURN)


## How far back a trip photo stands: the Ring on a high platform is seen over its edge from afar.
static func _reach(spec: DroneSetSpec) -> float:
	var lift: float = spec.ring_position.y
	return 1.0 + lift / 6.0 if lift > 3.0 else 1.0


static func _eye(spec: DroneSetSpec, centre: Vector3, angle: float, distance: float) -> Vector3:
	var point: Vector3 = centre + Vector3(sin(angle), 0, cos(angle)) * distance
	point.x = clampf(point.x, -DroneScatter.EDGE, DroneScatter.EDGE)
	point.z = clampf(point.z, -DroneScatter.EDGE, DroneScatter.EDGE)
	point.y = spec.ground_height(point.x, point.z)
	if spec.water != null and spec.water.edge(Vector2(point.x, point.z)) > 0.0:
		point.y = maxf(point.y, spec.water.level)
	point.y += EYE_HEIGHT
	return point


static func _place(spec: DroneSetSpec, eye: Vector3, target: Vector3) -> void:
	spec.camera_position = eye
	spec.camera_target = target
	spec.camera_fov = FOV


static func _rng(spec: DroneSetSpec, kind: String, index: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = spec.seed_value ^ ConsoleLog.stable_hash("ground_%s_%d" % [kind, index])
	return rng
