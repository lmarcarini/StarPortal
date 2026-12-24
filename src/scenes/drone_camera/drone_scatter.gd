class_name DroneScatter
extends RefCounted
## Where layers put props: places the Drone's camera will see, on the ground, clear of the Ring
## and of the line of sight to it. Pure; each call draws only from the generator it is given.
## Bible: docs/content/act1-locations.md section 6 (way 1, props)

## Props stay this near the middle of the ground (its edge is at 60 metres).
const EDGE: float = 52.0
## How far a prop stays from the line between the camera and the Ring.
const CORRIDOR: float = 2.4
## Room left on either side of a view that [method clear_view] opens, past a plant's own breadth.
const VIEW_GAP: float = 0.5
const _PLANTS: Array[StringName] = [&"tree", &"fungus", &"shrub", &"tuft"]


## The horizontal direction the Drone looks (a unit vector).
static func forward(spec: DroneSetSpec) -> Vector3:
	var direction: Vector3 = spec.ring_position - spec.camera_position
	direction.y = 0.0
	if direction.length() < 0.001:
		return Vector3(0, 0, -1)
	return direction.normalized()


## The horizontal distance from the camera to the Ring.
static func ring_ahead(spec: DroneSetSpec) -> float:
	var offset: Vector3 = spec.ring_position - spec.camera_position
	return Vector2(offset.x, offset.z).length()


## The turn about the vertical axis, from the Ring, of the direction toward the camera.
static func toward_camera(spec: DroneSetSpec) -> float:
	var offset: Vector3 = spec.camera_position - spec.ring_position
	return atan2(offset.x, offset.z)


## The point on the ground [param ahead] metres in front of the camera and [param lateral]
## metres to its right.
static func at(spec: DroneSetSpec, ahead: float, lateral: float) -> Vector3:
	var look: Vector3 = forward(spec)
	var point: Vector3 = spec.camera_position + look * ahead + Vector3(-look.z, 0, look.x) * lateral
	point.y = spec.ground_height(point.x, point.z)
	return point


## The point on the ground at [param angle] and [param distance] from the Ring.
static func around_ring(spec: DroneSetSpec, angle: float, distance: float) -> Vector3:
	var point: Vector3 = spec.ring_position + Vector3(sin(angle), 0, cos(angle)) * distance
	point.y = spec.ground_height(point.x, point.z)
	return point


## A random point the camera sees, between [param near] and [param far] metres ahead of it and
## at least [param clear_ring] metres from the Ring.
static func in_view(
	spec: DroneSetSpec, rng: RandomNumberGenerator, near: float, far: float, clear_ring: float
) -> Vector3:
	for _try: int in 10:
		var ahead: float = rng.randf_range(near, far)
		var point: Vector3 = at(spec, ahead, rng.randf_range(-0.6, 0.6) * ahead)
		if is_clear(spec, point, clear_ring):
			return point
	var last: Vector3 = at(spec, far, far * 0.5)
	if spec.water == null or spec.water.edge(Vector2(last.x, last.z)) < 0.0:
		return last
	return at(spec, near, near * 0.6)


## Moves the props of [param kinds] in [param spec] that stand inside a strip or water, or nearer
## than [param margin], back to its nearest dry side; one that would land on the Ring goes.
## [param edge] tells how far inside a place (Vector2) is, in metres.
static func clear_strip(
	spec: DroneSetSpec, edge: Callable, kinds: Array[StringName], margin: float
) -> void:
	var kept: Array[DronePropSpec] = []
	var ring := Vector2(spec.ring_position.x, spec.ring_position.z)
	for prop: DronePropSpec in spec.props:
		var flat := Vector2(prop.position.x, prop.position.z)
		var inside: float = edge.call(flat)
		if not kinds.has(prop.kind) or inside <= -margin:
			kept.append(prop)
			continue
		# Spread along the bank: what stood deeper goes further back.
		var wanted: float = margin + fmod(absf(inside) * 1.7, 6.0)
		for _step: int in 4:
			var gap: float = edge.call(flat)
			flat -= _uphill(edge, flat) * (gap + wanted)
		if edge.call(flat) > -margin * 0.5 or flat.distance_to(ring) < 3.5:
			continue
		prop.position = Vector3(flat.x, spec.ground_height(flat.x, flat.y), flat.y)
		kept.append(prop)
	spec.props = kept


## Takes away the plants of [param spec] that stand between the camera and [param point], so what
## is there shows.
static func clear_view(spec: DroneSetSpec, point: Vector3) -> void:
	var eye := Vector2(spec.camera_position.x, spec.camera_position.z)
	var end := Vector2(point.x, point.z)
	var kept: Array[DronePropSpec] = []
	for prop: DronePropSpec in spec.props:
		var flat := Vector2(prop.position.x, prop.position.z)
		var gap: float = flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, eye, end))
		if not _PLANTS.has(prop.kind) or gap > prop.size.x * 0.5 + VIEW_GAP:
			kept.append(prop)
	spec.props = kept


## The direction in which [param edge] grows fastest at [param flat].
static func _uphill(edge: Callable, flat: Vector2) -> Vector2:
	var right: float = edge.call(flat + Vector2(0.5, 0.0))
	var left: float = edge.call(flat - Vector2(0.5, 0.0))
	var down: float = edge.call(flat + Vector2(0.0, 0.5))
	var up: float = edge.call(flat - Vector2(0.0, 0.5))
	return Vector2(right - left, down - up).normalized()


## True when [param point] is on the ground, [param clear_ring] metres from the Ring off the
## line of sight to it and dry.
static func is_clear(spec: DroneSetSpec, point: Vector3, clear_ring: float) -> bool:
	if absf(point.x) > EDGE or absf(point.z) > EDGE:
		return false
	var flat := Vector2(point.x, point.z)
	var ring := Vector2(spec.ring_position.x, spec.ring_position.z)
	if flat.distance_to(ring) < clear_ring:
		return false
	if spec.water != null and spec.water.edge(flat) > -1.0:
		return false
	var eye := Vector2(spec.camera_position.x, spec.camera_position.z)
	return flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, eye, ring)) >= CORRIDOR
