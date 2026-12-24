class_name DroneWeatherLayer
extends DroneSetLayer
## The weather: snow in the frozen, rain or dust in storms, a cloud deck over storms and
## overcast skies, a darker, thicker air in a storm and heat shimmer where the heat cue shows.
## Runs after the sky layer and thickens its fog. Cues: storm, snow and ice, heat.
## Bible: docs/content/location-record.md section 4 (photo cues)

## Fog a storm's air has at least, by precipitation.
const _STORM_FOG: Dictionary[int, float] = {
	DroneSetSpec.Precip.RAIN: 0.012,
	DroneSetSpec.Precip.DUST: 0.018,
	DroneSetSpec.Precip.SNOW: 0.015,
}


func layer_id() -> StringName:
	return &"weather"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var is_stormy: bool = facts.weather != WorldDef.Weather.CALM
	var is_frozen: bool = spec.cues.has(PhotoCues.Cue.SNOW_ICE)
	if is_stormy:
		spec.precip = _storm_precip(facts, is_frozen)
		spec.precip_amount = (0.7 if facts.weather == WorldDef.Weather.STORMS else 1.0)
		spec.precip_amount *= rng.randf_range(0.85, 1.0)
	elif is_frozen_with_air(facts):
		spec.precip = DroneSetSpec.Precip.SNOW
		spec.precip_amount = rng.randf_range(0.2, 0.3)
	_set_clouds(facts, rng, spec, is_stormy)
	if spec.precip != DroneSetSpec.Precip.NONE and is_stormy:
		spec.fog_density = maxf(spec.fog_density, _STORM_FOG[spec.precip])
		if spec.precip == DroneSetSpec.Precip.DUST:
			spec.fog_color = spec.fog_color.lerp(Color(0.62, 0.5, 0.34), 0.6)
	if spec.cues.has(PhotoCues.Cue.HEAT) and facts.sun != WorldDef.Sun.HIDDEN:
		spec.shimmer = rng.randf_range(0.7, 1.0)


## True when light snow falls on a calm world: a frozen one with air to carry it.
static func is_frozen_with_air(facts: WorldFacts) -> bool:
	return facts.climate == WorldDef.Climate.FROZEN and facts.atmosphere != WorldDef.Atmosphere.NONE


func _storm_precip(facts: WorldFacts, is_frozen: bool) -> DroneSetSpec.Precip:
	if is_frozen:
		return DroneSetSpec.Precip.SNOW
	if facts.climate == WorldDef.Climate.ARID or facts.terrain == WorldDef.Terrain.DUNES:
		return DroneSetSpec.Precip.DUST
	return DroneSetSpec.Precip.RAIN


func _set_clouds(
	facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec, is_stormy: bool
) -> void:
	if facts.atmosphere == WorldDef.Atmosphere.NONE or facts.sky == WorldDef.SkyColour.BLACK:
		return
	var cover: float = rng.randf_range(0.1, 0.3)
	if facts.sky == WorldDef.SkyColour.OVERCAST:
		cover = rng.randf_range(0.8, 0.95)
	if is_stormy:
		cover = rng.randf_range(0.9, 1.0)
	spec.cloud_cover = cover
	var grey: float = 0.28 if is_stormy else 0.8
	spec.cloud_color = spec.sky_horizon.lerp(Color(grey, grey, grey), 0.65)
