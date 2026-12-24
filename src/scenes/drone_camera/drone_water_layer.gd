class_name DroneWaterLayer
extends DroneSetLayer
## The water in the picture: ponds; or a DroneWaterBody the ground is cut to hold (owner,
## 2026-12-21): a sea from a shore past the Ring to the horizon, a lake with a far bank, or a
## river winding away. Ponds lie beside the Ring and past it, cut into
## the ground, more of them in a marsh. The
## set's plants and rocks that would stand in the water are moved to its bank. On a frozen world
## ice floats on it. Around a Ring on the seabed the old sheet of water is kept. Cue: water.
## Bible: docs/content/location-record.md section 4 (photo cues)

## Tries for a low place for each piece of water.
const TRIES: int = 6
## How far past the Ring a shore lies, and a river's middle (m).
const SHORE: Vector2 = Vector2(15.0, 19.0)
const RIVER_AWAY: Vector2 = Vector2(9.5, 12.0)
## How far a river turns from lying straight across the view (radians), and its reach each way.
const RIVER_TURN: Vector2 = Vector2(0.45, 0.75)
const RIVER_REACH: float = 640.0
## Share of a cold world's water that is ice.
const ICE: float = 0.9
## Ponds: metres past the Ring and to its side, the first two for any standing water; their
## radius; and how much of the sky they mirror, so dark water shows on dark ground.
const POND_PLACES: Array[Vector2] = [
	Vector2(-1.0, 8.5), Vector2(7.0, -9.0), Vector2(-5.0, -6.5), Vector2(14.0, 6.0)
]
const POND_RADIUS: Vector2 = Vector2(2.6, 3.8)
const POND_SHINE: float = 0.45
const _MOVED: Array[StringName] = [&"tree", &"fungus", &"shrub", &"tuft", &"rock", &"crack"]


func layer_id() -> StringName:
	return &"water"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	if not spec.cues.has(PhotoCues.Cue.WATER):
		return
	var colour: Color = Color(0.2, 0.34, 0.44).lerp(spec.sky_horizon, 0.25)
	if facts.swamp_gas or facts.terrain == WorldDef.Terrain.MARSH:
		colour = Color(0.22, 0.3, 0.2)
	match facts.water:
		WorldDef.Water.STANDING:
			_ponds(facts, rng, spec, colour)
		WorldDef.Water.RIVERS:
			_body(facts, spec, _river(rng, spec), colour)
		WorldDef.Water.LAKE:
			_body(facts, spec, _open_water(DroneWaterBody.Kind.LAKE, rng, spec), colour)
		WorldDef.Water.SEA:
			if facts.ring_site == WorldDef.RingSite.SEABED:
				_sheet(rng, spec, _water(&"sea", 52.0, colour))
				return
			_body(facts, spec, _open_water(DroneWaterBody.Kind.SEA, rng, spec), colour)


## Fills [param body] at the lowest ground along its near edge, cuts the land for it and clears
## what stood there. Its prop (sea, lake or river) marks it for the cues; DroneWaterMesh draws it.
func _body(facts: WorldFacts, spec: DroneSetSpec, body: DroneWaterBody, colour: Color) -> void:
	var look: Vector3 = DroneScatter.forward(spec)
	var out := Vector2(look.x, look.z)
	var near: Vector2 = out * body.shore
	body.level = INF
	for step: int in range(-3, 4):
		var at: Vector2 = near + out.orthogonal() * step * 7.0
		body.level = minf(body.level, spec.natural_height(at.x, at.y))
	body.level -= 0.15
	body.color = colour
	if facts.climate == WorldDef.Climate.FROZEN or facts.terrain == WorldDef.Terrain.ICE:
		body.ice = ICE
	spec.water = body
	var kinds: Array[StringName] = [&"sea", &"lake", &"river"]
	var mark: DronePropSpec = _water(kinds[body.kind], 10.0, colour)
	mark.position = Vector3(near.x, body.level, near.y)
	DroneScatter.clear_strip(spec, body.edge, _MOVED, 1.5)
	spec.props.append(mark)


func _open_water(
	kind: DroneWaterBody.Kind, rng: RandomNumberGenerator, spec: DroneSetSpec
) -> DroneWaterBody:
	var look: Vector3 = DroneScatter.forward(spec)
	var body := DroneWaterBody.new()
	body.kind = kind
	body.toward = atan2(look.z, look.x)
	body.shore = snappedf(rng.randf_range(SHORE.x, SHORE.y), 0.01)
	return body


func _river(rng: RandomNumberGenerator, spec: DroneSetSpec) -> DroneWaterBody:
	var body: DroneWaterBody = _open_water(DroneWaterBody.Kind.RIVER, rng, spec)
	body.shore = snappedf(rng.randf_range(RIVER_AWAY.x, RIVER_AWAY.y), 0.01)
	var course := DroneCourse.new()
	var turn: float = rng.randf_range(RIVER_TURN.x, RIVER_TURN.y)
	course.origin = Vector2.from_angle(body.toward) * body.shore
	course.heading = body.toward + (PI / 2.0 - turn) * (1.0 if rng.randf() < 0.5 else -1.0)
	course.half_width = rng.randf_range(1.7, 2.4)
	course.widen = 0.022
	course.from = -RIVER_REACH
	course.to = RIVER_REACH
	body.course = course
	return body


## Ponds beside the Ring and past it: more of them in a marsh.
func _ponds(
	facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec, colour: Color
) -> void:
	var places: Array[Vector2] = POND_PLACES
	if facts.terrain != WorldDef.Terrain.MARSH:
		places = POND_PLACES.slice(0, 2)
	var shine: Color = colour.lerp(spec.sky_horizon, POND_SHINE)
	var flip: float = 1.0 if rng.randf() < 0.5 else -1.0
	var found: Array[Vector4] = []
	for place: Vector2 in places:
		var radius: float = rng.randf_range(POND_RADIUS.x, POND_RADIUS.y)
		var ahead: float = DroneScatter.ring_ahead(spec) + place.x + rng.randf_range(-1.0, 1.0)
		var lateral: float = place.y * flip
		var at: Vector3 = DroneScatter.at(spec, ahead, lateral)
		var level: float = _spread(spec, ahead, lateral, radius).x + 0.05
		found.append(Vector4(at.x, level, at.z, radius))
		var pond: DronePropSpec = _water(&"pond", radius + 0.8, shine)
		pond.position = Vector3(at.x, level, at.z)
		spec.props.append(pond)
	spec.ponds = found
	DroneScatter.clear_strip(spec, _pond_edge.bind(found), _MOVED, 1.0)


## How far [param at] is inside the nearest of [param ponds], in metres.
static func _pond_edge(at: Vector2, ponds: Array[Vector4]) -> float:
	var inside: float = -INF
	for pond: Vector4 in ponds:
		inside = maxf(inside, pond.w - at.distance_to(Vector2(pond.x, pond.z)))
	return inside


## A disc whose near edge lies a little past the Ring.
func _sheet(rng: RandomNumberGenerator, spec: DroneSetSpec, sheet: DronePropSpec) -> void:
	var radius: float = sheet.size.x / 2.0
	var from: float = DroneScatter.ring_ahead(spec) + radius + 5.0
	sheet.position = _lowest(rng, spec, Vector3(from, from + 6.0, 0.0), radius)
	spec.props.append(sheet)


func _water(kind: StringName, radius: float, colour: Color) -> DronePropSpec:
	return DronePropSpec.create(
		kind, Vector3.ZERO, Vector3(radius * 2.0, 0.1, radius * 2.0), colour
	)


## The place, among a few tries [param search].x to [param search].y metres in front of the
## camera and clear of the Ring by [param search].z (0 for no check), whose ground is flattest
## across [param radius]; y is the water level there (the lowest ground under it).
func _lowest(
	rng: RandomNumberGenerator, spec: DroneSetSpec, search: Vector3, radius: float
) -> Vector3:
	var best := Vector3.ZERO
	var best_range: float = INF
	var best_low: float = 0.0
	for _try: int in TRIES:
		var distance: float = rng.randf_range(search.x, search.y)
		var lateral: float = rng.randf_range(-0.5, 0.5) * distance
		var at: Vector3 = DroneScatter.at(spec, distance, lateral)
		if search.z > 0.0 and not DroneScatter.is_clear(spec, at, search.z):
			continue
		var spread: Vector2 = _spread(spec, distance, lateral, radius)
		if spread.y - spread.x < best_range:
			best_range = spread.y - spread.x
			best = at
			best_low = spread.x
	if best_range == INF:
		best = DroneScatter.at(spec, search.y, search.y * 0.5)
		best_low = best.y
	best.y = best_low + 0.05
	return best


## The lowest and highest ground within [param radius] of the place.
func _spread(spec: DroneSetSpec, ahead: float, lateral: float, radius: float) -> Vector2:
	var low: float = DroneScatter.at(spec, ahead, lateral).y
	var high: float = low
	for angle: float in [0.0, 1.6, 3.1, 4.7]:
		var height: float = (
			DroneScatter.at(spec, ahead + cos(angle) * radius, lateral + sin(angle) * radius).y
		)
		low = minf(low, height)
		high = maxf(high, height)
	return Vector2(low, high)
