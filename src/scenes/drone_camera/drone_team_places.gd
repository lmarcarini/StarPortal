class_name DroneTeamPlaces
extends RefCounted
## Where an expedition team stands in a Drone set: near the Ring, in front of it, where the Drone's
## photo shows them, clear of the props, of water and of the Drone's way out of the Ring. The set
## itself never changes for them, so the picture of a world is the same with or without a team.
## Pure: the same set and team size always give the same places.
## Bible: docs/content/location-record.md section 4 (Step 3, a team in the picture)

## Nearest and furthest a person stands from the Ring, on open ground.
const NEAR: float = 3.4
const FAR: float = 9.0
## The same on a deck (a ledge or platform the Ring stands on), which has little room.
const DECK_NEAR: float = 1.4
const DECK_FAR: float = 4.5
## Room between two people, and how far apart a team spreads before it costs.
const APART: float = 1.5
const TOGETHER: float = 4.0
## How far they stay from the straight line the Drone flies out along.
const WAY_OUT: float = 1.1
## Nearest a person stands to the Drone when it takes the photo.
const FROM_EYE: float = 5.0
## Largest turn off the photo's middle at which a person still shows (radians).
const VIEW_HALF: float = 0.6
## Two people nearer than this in the photo hide one another (radians from the Drone).
const BEHIND: float = 0.07
## How far the person who walks goes from their place.
const STROLL: float = 2.6

const _SALT: String = "team"
const _TRIES: int = 70
## Props under this height lie flat: people stand on them.
const _FLAT: float = 0.3
## Props whose foot is this far over the ground are overhead.
const _OVERHEAD: float = 2.5
const _DECKS: Array[StringName] = [&"ledge", &"lantern_platform"]
## Props people stand in or under.
const _OPEN: Array[StringName] = [&"garden_dome", &"tuft", &"flowers", &"spore_cloud", &"ring_pool"]
const _TREES: Array[StringName] = [&"tree", &"fungus"]
## Stones in circles round the Ring: the team stays inside the first.
const _CIRCLE: StringName = &"marker_ring"


## Returns the places of a team of [param count] in [param spec], the leader's first.
static func of(spec: DroneSetSpec, count: int) -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = spec.seed_value ^ ConsoleLog.stable_hash(_SALT)
	var blocks: Array[Vector3] = obstacles(spec)
	var deck: DronePropSpec = deck_of(spec)
	var places: Array[Vector3] = []
	for _person: int in count:
		var best := Vector3.ZERO
		var least: float = INF
		for _try: int in _TRIES:
			var place: Vector3 = _candidate(spec, deck, rng)
			var cost: float = _cost(spec, blocks, place) + _crowding(spec, places, place)
			if deck != null and not is_on_deck(deck, place):
				cost += 20.0
			if cost < least:
				least = cost
				best = place
		places.append(best)
	return places


## Returns where the person at [param from] walks to and back from: the clearest place
## STROLL metres away, or [param from] itself when there is no clear one.
static func stroll(spec: DroneSetSpec, places: Array[Vector3], from: Vector3) -> Vector3:
	if deck_of(spec) != null:
		return from
	var blocks: Array[Vector3] = obstacles(spec)
	for index: int in 12:
		var to: Vector3 = from + Vector3(STROLL, 0, 0).rotated(Vector3.UP, TAU * index / 12.0)
		var is_open: bool = true
		for share: float in [0.35, 0.7, 1.0]:
			var step: Vector3 = _grounded(spec, from.lerp(to, share))
			var others: Array[Vector3] = places.duplicate()
			others.erase(from)
			is_open = is_open and _cost(spec, blocks, step) + _crowding(spec, others, step) < 1.0
		if is_open:
			return _grounded(spec, to)
	return from


## [param place] on what one stands on there in [param spec]: the ground, or the Ring's deck.
static func standing(spec: DroneSetSpec, place: Vector3) -> Vector3:
	var deck: DronePropSpec = deck_of(spec)
	if deck != null and is_on_deck(deck, place):
		return Vector3(place.x, deck.position.y + deck.size.y, place.z)
	return _grounded(spec, place)


## How bad [param place] is to stand or put something down in [param spec]: 0 when it is clear, dry
## and on the deck where there is one.
static func trouble(spec: DroneSetSpec, place: Vector3) -> float:
	var deck: DronePropSpec = deck_of(spec)
	var off: float = 20.0 if deck != null and not is_on_deck(deck, place) else 0.0
	return off + _cost(spec, obstacles(spec), place)


## The deck the Ring of [param spec] stands on, or null when it stands on the ground.
static func deck_of(spec: DroneSetSpec) -> DronePropSpec:
	for prop: DronePropSpec in spec.props:
		if _DECKS.has(prop.kind):
			return prop
	return null


## True when [param place] is on [param deck], a step in from its edge.
static func is_on_deck(deck: DronePropSpec, place: Vector3) -> bool:
	var local: Vector3 = (place - deck.position).rotated(Vector3.UP, -deck.yaw)
	return absf(local.x) < deck.size.x * 0.5 - 0.4 and absf(local.z) < deck.size.z * 0.5 - 0.4


## What stands near the Ring of [param spec], as (x, z, radius) in x, y and z. A negative radius
## is a circle to stay inside of.
static func obstacles(spec: DroneSetSpec) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for prop: DronePropSpec in spec.props:
		if _DECKS.has(prop.kind) or _OPEN.has(prop.kind) or DroneThermal.is_hidden(prop.kind):
			continue
		if prop.kind == _CIRCLE:
			found.append(Vector3(prop.position.x, prop.position.z, -prop.size.x))
			continue
		var is_flat: bool = prop.size.y < _FLAT
		var foot: float = prop.position.y - spec.ground_height(prop.position.x, prop.position.z)
		if is_flat or foot > _OVERHEAD:
			continue
		var share: float = 0.25 if _TREES.has(prop.kind) else 0.5
		var radius: float = maxf(prop.size.x, prop.size.z) * share
		if Vector2(prop.position.x, prop.position.z).length() - radius < FAR + 6.0:
			found.append(Vector3(prop.position.x, prop.position.z, radius))
	return found


static func _candidate(
	spec: DroneSetSpec, deck: DronePropSpec, rng: RandomNumberGenerator
) -> Vector3:
	var angle: float = DroneScatter.toward_camera(spec) + rng.randf_range(-1.5, 1.5)
	if deck == null:
		return DroneScatter.around_ring(spec, angle, rng.randf_range(NEAR, FAR))
	var place: Vector3 = DroneScatter.around_ring(spec, angle, rng.randf_range(DECK_NEAR, DECK_FAR))
	place.y = deck.position.y + deck.size.y
	return place


static func _grounded(spec: DroneSetSpec, place: Vector3) -> Vector3:
	return Vector3(place.x, spec.ground_height(place.x, place.z), place.z)


## How bad [param place] is for a person (0: clear, in view and dry).
static func _cost(spec: DroneSetSpec, blocks: Array[Vector3], place: Vector3) -> float:
	var flat := Vector2(place.x, place.z)
	var eye := Vector2(spec.camera_position.x, spec.camera_position.z)
	var ring := Vector2(spec.ring_position.x, spec.ring_position.z)
	var cost: float = 0.0
	var gap: float = eye.distance_to(flat)
	if gap < FROM_EYE:
		cost += 10.0
	if absf((ring - eye).angle_to(flat - eye)) > VIEW_HALF:
		cost += 10.0
	if flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, eye, ring)) < WAY_OUT:
		cost += 10.0
	if _is_wet(spec, flat):
		cost += 30.0
	for block: Vector3 in blocks:
		var at := Vector2(block.x, block.y)
		if block.z < 0.0:
			cost += 10.0 if at.distance_to(flat) > -block.z - 0.8 else 0.0
		elif at.distance_to(flat) < block.z + 0.4:
			cost += 10.0
		elif at.distance_to(Geometry2D.get_closest_point_to_segment(at, eye, flat)) < block.z:
			cost += 3.0
	return cost


static func _is_wet(spec: DroneSetSpec, flat: Vector2) -> bool:
	if spec.water != null and spec.water.edge(flat) > -1.0:
		return true
	for pond: Vector4 in spec.ponds:
		var is_near: bool = flat.distance_to(Vector2(pond.x, pond.z)) < pond.w + spec.POND_BANK
		if is_near and spec.ground_height(flat.x, flat.y) < pond.y + 0.1:
			return true
	return false


## What standing at [param place] costs beside the people at [param places].
static func _crowding(spec: DroneSetSpec, places: Array[Vector3], place: Vector3) -> float:
	var cost: float = 0.0
	for other: Vector3 in places:
		if other.distance_to(place) < APART:
			cost += 10.0
		var eye := Vector2(spec.camera_position.x, spec.camera_position.z)
		var to_other: Vector2 = Vector2(other.x, other.z) - eye
		if absf(to_other.angle_to(Vector2(place.x, place.z) - eye)) < BEHIND:
			cost += 4.0
	if not places.is_empty():
		cost += maxf(places[0].distance_to(place) - TOGETHER, 0.0) * 0.4
	return cost
