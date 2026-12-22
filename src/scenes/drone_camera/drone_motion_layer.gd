class_name DroneMotionLayer
extends DroneSetLayer
## What moves far off in a Drone set, by what the world is: birds where animals live, dust over
## dry ground, blown snow in the cold, mist on marshes, curtains of rain in a storm, and the
## shadows of clouds crossing the land under a broken sky. Where there is no air nothing moves.
## Runs after the weather and the Ring, whose wind, sky and eye it reads.
## Bible: docs/content/act1-locations.md section 6 (way 1, things that move)

const BIRDS: StringName = &"birds"
const DUST: StringName = &"dust"
const SNOW: StringName = &"snow"
const MIST: StringName = &"mist"
const RAIN: StringName = &"rain"
## Wind speed (m/s) on a calm world and in a storm.
const CALM_WIND: float = 3.0
const STORM_WIND: float = 13.0
## Clouds throw shadows when they cover this much of the sky.
const SHADOW_COVER: Vector2 = Vector2(0.08, 0.7)
const SHADOW: float = 0.34
## How many sheets of drift stand round the set, and how near and far (m).
const SHEETS: int = 14
const SHEET_AWAY: Vector2 = Vector2(75.0, 380.0)
## Width and height (m) of a sheet, by kind.
const SHEET_SIZE: Dictionary[StringName, Vector2] = {
	DUST: Vector2(150.0, 16.0),
	SNOW: Vector2(150.0, 9.0),
	MIST: Vector2(170.0, 7.0),
	RAIN: Vector2(190.0, 90.0),
}
## Flocks, and the birds in each.
const FLOCKS: int = 3
const FLOCK: Vector2i = Vector2i(9, 22)


func layer_id() -> StringName:
	return &"motion"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	if facts.atmosphere == WorldDef.Atmosphere.NONE:
		return
	if facts.ring_site in [WorldDef.RingSite.SEABED, WorldDef.RingSite.SEALED_DOME]:
		return
	var is_stormy: bool = facts.weather != WorldDef.Weather.CALM
	var speed: float = (STORM_WIND if is_stormy else CALM_WIND) * rng.randf_range(0.8, 1.2)
	spec.wind = Vector2.from_angle(rng.randf_range(0.0, TAU)) * speed
	var is_broken: bool = spec.cloud_cover >= SHADOW_COVER.x and spec.cloud_cover <= SHADOW_COVER.y
	if is_broken and spec.sun_energy > 0.0:
		spec.cloud_shadow = SHADOW
	var drift: StringName = drift_of(facts, spec)
	if not drift.is_empty():
		_sheets(drift, rng, spec)
	if facts.animals in [WorldDef.Animals.PRESENT, WorldDef.Animals.LARGE] and not is_stormy:
		_flocks(facts, rng, spec)


## What the air carries on [param facts]' world; &"" for nothing.
static func drift_of(facts: WorldFacts, spec: DroneSetSpec) -> StringName:
	match spec.precip:
		DroneSetSpec.Precip.RAIN:
			return RAIN
		DroneSetSpec.Precip.DUST:
			return DUST
		DroneSetSpec.Precip.SNOW:
			return SNOW
	if facts.terrain == WorldDef.Terrain.MARSH or facts.swamp_gas:
		return MIST
	if spec.cues.has(PhotoCues.Cue.SNOW_ICE):
		return SNOW
	if facts.terrain == WorldDef.Terrain.DUNES or facts.climate == WorldDef.Climate.ARID:
		return DUST
	return &""


func _sheets(kind: StringName, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	for index: int in SHEETS:
		var mover := DroneMoverSpec.new()
		mover.kind = kind
		var share: float = (index + rng.randf()) / SHEETS
		var away: float = lerpf(SHEET_AWAY.x, SHEET_AWAY.y, rng.randf())
		var angle: float = TAU * share * 3.0
		mover.position = Vector3(cos(angle) * away, 0.0, sin(angle) * away)
		mover.size = SHEET_SIZE[kind] * rng.randf_range(0.7, 1.25)
		mover.color = _sheet_colour(kind, spec)
		mover.phase = rng.randf_range(0.0, 100.0)
		spec.movers.append(mover)


static func _sheet_colour(kind: StringName, spec: DroneSetSpec) -> Color:
	match kind:
		DUST:
			return spec.ground_color.lightened(0.25).lerp(spec.fog_color, 0.25)
		SNOW:
			return spec.fog_color.lerp(Color.WHITE, 0.6)
		RAIN:
			return spec.cloud_color.lerp(spec.fog_color, 0.3)
	return spec.fog_color.lightened(0.15)


## The first flock is in the photo beside the Ring, the second where the flight first looks.
func _flocks(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var look: Vector3 = DroneScatter.forward(spec)
	var ahead: float = atan2(look.z, look.x)
	var turns: Array[float] = [0.3, PI + 0.15, PI * 0.6]
	var big: float = 1.7 if facts.animals == WorldDef.Animals.LARGE else 1.0
	for index: int in FLOCKS:
		var mover := DroneMoverSpec.new()
		mover.kind = BIRDS
		var side: float = 1.0 if rng.randf() < 0.5 else -1.0
		var angle: float = ahead + turns[index] * side
		var away: float = rng.randf_range(110.0, 190.0)
		var up: float = away * rng.randf_range(0.14, 0.24)
		mover.position = Vector3(cos(angle) * away, up, sin(angle) * away)
		mover.size = Vector2(2.4, 1.0) * big
		mover.count = rng.randi_range(FLOCK.x, FLOCK.y)
		mover.color = Color(0.09, 0.09, 0.1).lerp(spec.fog_color, 0.12)
		mover.phase = rng.randf_range(0.0, 100.0)
		spec.movers.append(mover)
