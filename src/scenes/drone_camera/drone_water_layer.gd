class_name DroneWaterLayer
extends DroneSetLayer
## Standing water in the picture: ponds, a river across the view, a lake or a sea behind the
## Ring. Each is set at the lowest of a few tries, so it lies in a hollow of the ground. Cue:
## water.
## Bible: docs/content/location-record.md section 4 (photo cues)

## Tries for a low place for each piece of water.
const TRIES: int = 6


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
			_pond(rng, spec, colour)
			_pond(rng, spec, colour)
		WorldDef.Water.RIVERS:
			_river(rng, spec, colour)
		WorldDef.Water.LAKE:
			_sheet(rng, spec, _water(&"lake", rng.randf_range(10.0, 14.0), colour))
		WorldDef.Water.SEA:
			_sheet(rng, spec, _water(&"sea", 52.0, colour))


func _pond(rng: RandomNumberGenerator, spec: DroneSetSpec, colour: Color) -> void:
	var radius: float = rng.randf_range(2.4, 4.0)
	var pond: DronePropSpec = _water(&"pond", radius, colour)
	pond.position = _lowest(rng, spec, Vector3(6.0, 30.0, radius + 3.0), radius)
	spec.props.append(pond)


## A disc whose near edge lies a little past the Ring.
func _sheet(rng: RandomNumberGenerator, spec: DroneSetSpec, sheet: DronePropSpec) -> void:
	var radius: float = sheet.size.x / 2.0
	var from: float = DroneScatter.ring_ahead(spec) + radius + 5.0
	sheet.position = _lowest(rng, spec, Vector3(from, from + 6.0, 0.0), radius)
	spec.props.append(sheet)


func _river(rng: RandomNumberGenerator, spec: DroneSetSpec, colour: Color) -> void:
	var ahead: float = DroneScatter.ring_ahead(spec) + rng.randf_range(7.0, 11.0)
	var level: float = INF
	for step: int in range(-3, 4):
		level = minf(level, DroneScatter.at(spec, ahead, step * 8.0).y)
	var at: Vector3 = DroneScatter.at(spec, ahead, 0.0)
	at.y = level + 0.05
	var prop: DronePropSpec = _water(&"river", 40.0, colour)
	prop.position = at
	prop.size = Vector3(80.0, 0.2, rng.randf_range(3.0, 4.5))
	var look: Vector3 = DroneScatter.forward(spec)
	spec.props.append(prop.with_yaw(atan2(-look.z, look.x) + PI / 2.0 + rng.randf_range(-0.2, 0.2)))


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
