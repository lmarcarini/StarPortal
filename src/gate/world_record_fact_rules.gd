class_name WorldRecordFactRules
extends RefCounted
## The location record's hidden facts of a procedural world (climate, terrain, weather, water,
## plants, animals, location type, Ring site, temperature extremes, gravity, day length, swamp
## gas, anomaly and resources), derived like the rest of its facts from stable rolls of its id
## (WorldFactRules.roll), after the biome, air, temperature, life and structures. Each fact
## follows from those before it, so the facts always agree (consistency_errors() is empty):
## no tropical ice, no weather without air, swamp gas only over marsh. Pure static.
## Bible: docs/content/location-record.md sections 4 and 5,
## docs/content/act1-locations.md section 3 (conditions)

const _B := WorldDef.Biome
const _A := WorldDef.Atmosphere
const _C := WorldDef.Climate
const _T := WorldDef.Terrain
const _W := WorldDef.Water
const _R := WorldDef.RingSite
const _N := WorldDef.Amount

## Average temperature (°C) at or below which a world is frozen.
const FROZEN_AT_C: int = -10
## Average temperature (°C) at or above which a forest world is tropical.
const TROPICAL_AT_C: int = 24
## Average temperature (°C) at or above which any world is arid.
const ARID_AT_C: int = 30

## Terrains per biome (indexed by WorldDef.Biome): [terrain, weight] pairs, weights summing to 100.
## Mountains are rare (a Moderate Environmental threat on their own).
const _TERRAIN_BY_BIOME: Array = [
	[[_T.FLAT, 55], [_T.BROKEN, 40], [_T.MOUNTAINOUS, 5]],
	[[_T.ICE, 50], [_T.FLAT, 23], [_T.BROKEN, 22], [_T.MOUNTAINOUS, 5]],
	[[_T.DUNES, 50], [_T.FLAT, 23], [_T.BROKEN, 22], [_T.MOUNTAINOUS, 5]],
	[[_T.FLAT, 50], [_T.BROKEN, 25], [_T.MOUNTAINOUS, 5], [_T.MARSH, 20]],
	[[_T.FLAT, 35], [_T.BROKEN, 35], [_T.MOUNTAINOUS, 5], [_T.MARSH, 25]],
]
## Surface water per biome (indexed by WorldDef.Biome), for worlds with air and no marsh.
const _WATER_BY_BIOME: Array = [
	[_W.NONE],
	[_W.NONE, _W.NONE, _W.LAKE, _W.SEA],
	[_W.NONE, _W.NONE, _W.NONE, _W.STANDING],
	[_W.NONE, _W.STANDING, _W.RIVERS, _W.LAKE],
	[_W.STANDING, _W.RIVERS, _W.RIVERS, _W.LAKE, _W.SEA],
]
## Temperature swing (°C) either side of the average per atmosphere: [least, most].
const _SWING_BY_AIR: Array = [[30, 60], [15, 30], [5, 15], [5, 15]]
## Percent weights per value, in enum order.
const _WEATHER_WEIGHTS: Array[int] = [72, 27, 1]
const _ANIMAL_WEIGHTS: Array[int] = [0, 40, 50, 10]
const _ANOMALY_WEIGHTS: Array[int] = [85, 13, 2]
const _MINERAL_WEIGHTS: Array[int] = [35, 35, 20, 10]
const _RARE_WEIGHTS: Array[int] = [90, 7, 2, 1]
const _ENERGY_WEIGHTS: Array[int] = [75, 20, 4, 1]
## Percent of worlds with ruins whose location type is RUINS; of the rest, percent of moons.
const RUINS_PERCENT: int = 5
const MOON_PERCENT: int = 25
## Percent of marsh worlds with swamp gas.
const SWAMP_GAS_PERCENT: int = 30
## Gravity runs from GRAVITY_MIN_PERCENT up, by two rolls of 0..GRAVITY_STEP (centred on 100).
const GRAVITY_MIN_PERCENT: int = 60
const GRAVITY_STEP: int = 40
## Day length runs from DAY_MIN_HOURS to DAY_MIN_HOURS + DAY_SPREAD_HOURS.
const DAY_MIN_HOURS: int = 12
const DAY_SPREAD_HOURS: int = 48


## Fills the record facts of [param facts] for the procedural world id [param id]. Reads the
## biome, atmosphere, temperature, life and structures already on [param facts].
static func derive_into(facts: WorldFacts, id: String) -> void:
	facts.climate = climate_for(facts.biome, facts.atmosphere, facts.temperature_c)
	var swing: Array = _SWING_BY_AIR[facts.atmosphere]
	var low: int = swing[0]
	var high: int = swing[1]
	facts.temperature_coldest_c = facts.temperature_c - low - _roll(id, "cold", high - low + 1)
	facts.temperature_hottest_c = facts.temperature_c + low + _roll(id, "heat", high - low + 1)
	var terrains: Array = _TERRAIN_BY_BIOME[facts.biome]
	facts.terrain = _weighted_pick(id, "terrain", terrains) as WorldDef.Terrain
	facts.water = _water(id, facts)
	facts.weather = WorldDef.Weather.CALM
	if facts.atmosphere != _A.NONE:
		facts.weather = _weighted(id, "weather", _WEATHER_WEIGHTS) as WorldDef.Weather
	facts.plants = _plants(id, facts)
	facts.animals = _animals(id, facts.life)
	facts.swamp_gas = facts.terrain == _T.MARSH and _roll(id, "swamp_gas", 100) < SWAMP_GAS_PERCENT
	facts.location_type = _location_type(id, facts.structures)
	facts.ring_site = _ring_site(id, facts)
	facts.gravity_percent = (
		GRAVITY_MIN_PERCENT
		+ _roll(id, "gravity", GRAVITY_STEP + 1)
		+ _roll(id, "gravity_2", GRAVITY_STEP + 1)
	)
	facts.day_length_hours = DAY_MIN_HOURS + _roll(id, "day", DAY_SPREAD_HOURS + 1)
	facts.anomaly = _weighted(id, "anomaly", _ANOMALY_WEIGHTS) as WorldDef.Anomaly
	facts.minerals = _weighted(id, "minerals", _MINERAL_WEIGHTS) as WorldDef.Amount
	facts.rare_material = _weighted(id, "rare", _RARE_WEIGHTS) as WorldDef.Amount
	facts.energy_potential = _weighted(id, "energy", _ENERGY_WEIGHTS) as WorldDef.Amount


## The climate of a world with [param biome], [param air] and average [param temperature_c]:
## TOXIC with toxic air, FROZEN at FROZEN_AT_C or below, TROPICAL for a forest at
## TROPICAL_AT_C or above, ARID for a desert or at ARID_AT_C or above, else TEMPERATE.
static func climate_for(
	biome: WorldDef.Biome, air: WorldDef.Atmosphere, temperature_c: int
) -> WorldDef.Climate:
	if air == _A.TOXIC:
		return _C.TOXIC
	if temperature_c <= FROZEN_AT_C:
		return _C.FROZEN
	if biome == _B.FOREST and temperature_c >= TROPICAL_AT_C:
		return _C.TROPICAL
	if biome == _B.DESERT or temperature_c >= ARID_AT_C:
		return _C.ARID
	return _C.TEMPERATE


## Returns what does not fit together in [param facts], empty when consistent: temperatures
## out of order; a toxic climate without toxic air; a frozen world above 0 °C average or a
## tropical one below 18 °C; ice (terrain or cave) off a frozen world; dunes off an arid or
## toxic one; swamp gas off marsh, marsh without water; a Ring in water without a lake or sea;
## a canopy without dense plants; weather, plants or animals without air; plants or animals
## on a lifeless world, no plants on a world with plant life, no animals on one with animals.
static func consistency_errors(facts: WorldFacts) -> Array[String]:
	var checks: Dictionary[String, bool] = {
		"temperatures out of order":
		(
			facts.temperature_coldest_c > facts.temperature_c
			or facts.temperature_hottest_c < facts.temperature_c
		),
		"toxic climate without toxic air":
		facts.climate == _C.TOXIC and facts.atmosphere != _A.TOXIC,
		"frozen but warm": facts.climate == _C.FROZEN and facts.temperature_c > 0,
		"tropical but cool": facts.climate == _C.TROPICAL and facts.temperature_c < 18,
		"ice off a frozen world": _is_icy(facts) and facts.climate != _C.FROZEN,
		"dunes off an arid world":
		facts.terrain == _T.DUNES and facts.climate not in [_C.ARID, _C.TOXIC],
		"swamp gas off marsh": facts.swamp_gas and facts.terrain != _T.MARSH,
		"marsh without water": facts.terrain == _T.MARSH and facts.water == _W.NONE,
		"Ring in water without a lake or sea":
		facts.ring_site in [_R.IN_WATER, _R.SEABED] and facts.water not in [_W.LAKE, _W.SEA],
		"canopy without dense plants":
		facts.ring_site == _R.CANOPY and facts.plants != WorldDef.Plants.DENSE,
		"weather or life without air": facts.atmosphere == _A.NONE and _has_weather_or_life(facts),
	}
	var errors: Array[String] = []
	for message: String in checks:
		if checks[message]:
			errors.append(message)
	errors.append_array(_life_errors(facts))
	return errors


static func _life_errors(facts: WorldFacts) -> Array[String]:
	var no_plants: bool = facts.plants == WorldDef.Plants.NONE
	var no_animals: bool = facts.animals == WorldDef.Animals.NONE
	match facts.life:
		WorldDef.Life.NONE:
			if not no_plants or not no_animals:
				return ["plants or animals on a lifeless world"]
		WorldDef.Life.PLANTS:
			if no_plants:
				return ["no plants on a world with plant life"]
		WorldDef.Life.ANIMALS:
			if no_animals:
				return ["no animals on a world with animal life"]
	return []


static func _is_icy(facts: WorldFacts) -> bool:
	return facts.terrain == _T.ICE or facts.ring_site == _R.ICE_CAVE


static func _has_weather_or_life(facts: WorldFacts) -> bool:
	return (
		facts.weather != WorldDef.Weather.CALM
		or facts.plants != WorldDef.Plants.NONE
		or facts.animals != WorldDef.Animals.NONE
	)


static func _water(id: String, facts: WorldFacts) -> WorldDef.Water:
	if facts.atmosphere == _A.NONE:
		return _W.NONE
	if facts.terrain == _T.MARSH:
		return _W.STANDING
	var waters: Array = _WATER_BY_BIOME[facts.biome]
	return _pick(id, "water", waters) as WorldDef.Water


static func _plants(id: String, facts: WorldFacts) -> WorldDef.Plants:
	if facts.life == WorldDef.Life.NONE or facts.atmosphere == _A.NONE:
		return WorldDef.Plants.NONE
	if facts.biome == _B.FOREST or facts.climate == _C.TROPICAL:
		return WorldDef.Plants.DENSE
	if facts.biome == _B.STEPPE and _roll(id, "plants", 2) == 1:
		return WorldDef.Plants.DENSE
	return WorldDef.Plants.SPARSE


static func _animals(id: String, life: WorldDef.Life) -> WorldDef.Animals:
	if life == WorldDef.Life.PEOPLE:
		return WorldDef.Animals.PRESENT
	if life != WorldDef.Life.ANIMALS:
		return WorldDef.Animals.NONE
	return _weighted(id, "animals", _ANIMAL_WEIGHTS) as WorldDef.Animals


static func _location_type(id: String, structures: WorldDef.Structures) -> WorldDef.LocationType:
	var percent: int = _roll(id, "location", 100)
	if structures == WorldDef.Structures.RUINS and percent < RUINS_PERCENT:
		return WorldDef.LocationType.RUINS
	if _roll(id, "moon", 100) < MOON_PERCENT:
		return WorldDef.LocationType.MOON
	return WorldDef.LocationType.PLANET


## One roll picks the site: a ledge on mountains, an ice cave on ice, a canopy in dense plants,
## in water on a lake or sea, half-buried anywhere, else open ground. Never SEABED or SEALED_DOME.
static func _ring_site(id: String, facts: WorldFacts) -> WorldDef.RingSite:
	var percent: int = _roll(id, "ring_site", 100)
	if percent < 5 and facts.terrain == _T.MOUNTAINOUS:
		return _R.LEDGE
	if percent < 20 and facts.terrain == _T.ICE:
		return _R.ICE_CAVE
	if percent < 7 and facts.plants == WorldDef.Plants.DENSE:
		return _R.CANOPY
	if percent < 30 and facts.water in [_W.LAKE, _W.SEA]:
		return _R.IN_WATER
	if percent >= 85:
		return _R.HALF_BURIED
	return _R.OPEN


static func _roll(id: String, salt: String, sides: int) -> int:
	return WorldFactRules.roll(id, "record_" + salt, sides)


static func _pick(id: String, salt: String, options: Array) -> int:
	var value: int = options[_roll(id, salt, options.size())]
	return value


## A value drawn from [param pairs] ([value, percent weight], weights summing to 100).
static func _weighted_pick(id: String, salt: String, pairs: Array) -> int:
	var percent: int = _roll(id, salt, 100)
	for pair: Array in pairs:
		var weight: int = pair[1]
		percent -= weight
		if percent < 0:
			var value: int = pair[0]
			return value
	var last: Array = pairs[pairs.size() - 1]
	var fallback: int = last[0]
	return fallback


## A value index drawn by [param weights] (percent, summing to 100).
static func _weighted(id: String, salt: String, weights: Array[int]) -> int:
	var percent: int = _roll(id, salt, 100)
	for index: int in weights.size():
		percent -= weights[index]
		if percent < 0:
			return index
	return weights.size() - 1
