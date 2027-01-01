class_name DroneTeamFacing
extends RefCounted
## Which way each person of a team faces in a Drone set for their task ([DroneTeamTasks]): a guard
## away from the Ring, a photographer towards something worth a picture, and whoever kneels at
## something on the ground to where there is room for it, seen from the side. Pure.
## Bible: docs/content/location-record.md section 4 (A team in the picture)

## Where the things on the ground stand, metres ahead of the person.
const AHEAD: float = 0.55
## How far a medic kneels from who they tend.
const BESIDE: float = 1.15
## Least height of a prop worth looking at, and how far away it may be.
const SIGHT_HEIGHT: float = 1.5
const SIGHT_RANGE := Vector2(5.0, 45.0)
const _WAYS: int = 12
## Props nobody looks at for long.
const _PLAIN: Array[StringName] = [&"tree", &"rock", &"shrub", &"fungus", &"canopy_leaves"]


## The way the person at [param index] of [param places] faces in [param spec] to do
## [param task], level and never zero.
static func of(spec: DroneSetSpec, places: Array[Vector3], index: int, task: StringName) -> Vector3:
	var place: Vector3 = places[index]
	var outward: Vector3 = _level(place - spec.ring_position, Vector3.BACK)
	match task:
		PersonField.SCAN, PersonField.LOOK, PersonField.SCOPE:
			if spec.horizon != null and spec.horizon.landmark != null:
				var yaw: float = spec.horizon.landmark.yaw
				outward = Vector3(cos(yaw), 0.0, sin(yaw))
			else:
				outward = _level(_sight(spec, place) - place, outward)
		PersonField.PHOTO, PersonField.NOTES:
			return _level(_sight(spec, place) - place, outward)
	if task in [PersonField.SCOPE, PersonField.LAPTOP, PersonField.SAMPLE, PersonField.BRUSH]:
		return _roomy(spec, places, index, outward if task == PersonField.SCOPE else Vector3.ZERO)
	if task == PersonField.KIT:
		return _roomy(spec, places, index, Vector3.ZERO)
	return outward


## Where a medic kneels to tend the person at [param patient] of [param places].
static func beside(spec: DroneSetSpec, places: Array[Vector3], patient: int) -> Vector3:
	var best: Vector3 = places[patient]
	var least: float = INF
	var side: Vector3 = _across(spec, places[patient])
	for step: int in _WAYS:
		var way: Vector3 = side.rotated(Vector3.UP, TAU * step / _WAYS)
		var place: Vector3 = DroneTeamPlaces.standing(spec, places[patient] + way * BESIDE)
		# Beside them as the Drone sees it, not in front or behind.
		var cost: float = DroneTeamPlaces.trouble(spec, place) + 1.0 - absf(way.dot(side))
		if cost < least:
			least = cost
			best = place
	return best


## The tallest thing near enough to [param place] to be worth a picture, or the Ring.
static func _sight(spec: DroneSetSpec, place: Vector3) -> Vector3:
	var best: Vector3 = spec.ring_position
	var tallest: float = SIGHT_HEIGHT
	for prop: DronePropSpec in spec.props:
		var far: float = prop.position.distance_to(place)
		if _PLAIN.has(prop.kind) or DroneThermal.is_hidden(prop.kind) or prop.size.y <= tallest:
			continue
		if far > SIGHT_RANGE.x and far < SIGHT_RANGE.y:
			tallest = prop.size.y
			best = prop.position
	return best


## The way with the most room AHEAD of the person at [param index]: dry, level and clear of props
## and people; of those alike, the nearest to [param wanted], or with none wanted the most
## side-on to the Drone.
static func _roomy(
	spec: DroneSetSpec, places: Array[Vector3], index: int, wanted: Vector3
) -> Vector3:
	var place: Vector3 = places[index]
	var side: Vector3 = _across(spec, place)
	var start: Vector3 = side if wanted == Vector3.ZERO else wanted
	var best: Vector3 = start
	var least: float = INF
	for step: int in _WAYS:
		var way: Vector3 = start.rotated(Vector3.UP, TAU * step / _WAYS)
		var ahead: Vector3 = DroneTeamPlaces.standing(spec, place + way * AHEAD)
		var cost: float = DroneTeamPlaces.trouble(spec, ahead) + absf(ahead.y - place.y) * 6.0
		for other: int in places.size():
			if other != index and places[other].distance_to(ahead) < 0.9:
				cost += 8.0
		cost += 1.0 - (absf(way.dot(side)) if wanted == Vector3.ZERO else way.dot(wanted))
		if cost < least:
			least = cost
			best = way
	return best


## The way across the Drone's picture at [param place].
static func _across(spec: DroneSetSpec, place: Vector3) -> Vector3:
	return _level(place - spec.camera_position, Vector3.FORWARD).cross(Vector3.UP)


static func _level(way: Vector3, instead: Vector3) -> Vector3:
	var flat := Vector3(way.x, 0.0, way.z)
	return flat.normalized() if flat.length() > 0.01 else instead
