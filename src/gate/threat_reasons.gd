class_name ThreatReasons
extends RefCounted
## The reasons a world is dangerous, as translation keys, read from its true facts. of() gives
## the reasons a GOOD-confidence single threat shows, stored with the threat in the world report
## when it reaches GOOD (WorldProgress.raise_threat_good). findings() gives, per threat category,
## each reason with the level it sets (ThreatRules takes the highest). Pure static.
## Bible: docs/content/m3-beyond-the-ring.md section 2 (threat and confidence never lie: good
## adds the reasons), docs/content/location-record.md section 3 (threat categories),
## docs/content/act1-locations.md section 3 (condition bands)

## Temperatures at or beyond these (°C) are a reason for of().
const COLD_LIMIT_C: int = -30
const HOT_LIMIT_C: int = 45

## Average temperature (°C) at or below which cold is Extreme (High), Moderate or a Low reason;
## a coldest at or below COLD_HARSH_C (the Harsh band, act1-locations.md section 3) alone is
## also Low. On an airless world the team works in suits, so Moderate cold or heat counts Low.
## Tuned with the PO (PR #664) so unguarded procedural worlds land near LOW 47%, MED 45%,
## HIGH 8%: toxic air and severe biohazard away from dense humid growth are Moderate, raised
## radiation and a moderate live mechanism Low, spores need a humid climate or standing water.
const COLD_EXTREME_C: int = -70
const COLD_MODERATE_C: int = -38
const COLD_HARSH_C: int = -25
const COLD_LOW_C: int = -10
## Average temperature (°C) at or above which heat is Extreme (High), Moderate or a Low
## reason; a hottest at or above HEAT_HARSH_C alone is also Low.
const HEAT_EXTREME_C: int = 70
const HEAT_HARSH_C: int = 45
const HEAT_LOW_C: int = 35
## Gravity (percent of Earth's) this far from 100 or more is Low; GRAVITY_MODERATE_OFF Moderate.
const GRAVITY_LOW_OFF: int = 25
const GRAVITY_MODERATE_OFF: int = 50
## Day lengths (hours) at or below the first or at or above the second are an Operational note.
const DAY_SHORT_HOURS: int = 16
const DAY_LONG_HOURS: int = 40

const _L := ThreatRules.Level
const _R := WorldDef.RingSite
## Level a Ring site sets for Environmental (falls) and Operational (getting in and out),
## indexed by WorldDef.RingSite.
## A sealed dome is no fall hazard; like the seabed it is beyond any team (Operational High).
const _RING_ENVIRONMENTAL: Array[int] = [0, 3, 0, 2, 0, 0, 0, 0]
const _RING_OPERATIONAL: Array[int] = [0, 2, 1, 2, 1, 2, 3, 3]
const _RING_KEYS: Array[StringName] = [
	&"",
	&"THREAT_REASON_RING_LEDGE",
	&"THREAT_REASON_RING_HALF_BURIED",
	&"THREAT_REASON_RING_CANOPY",
	&"THREAT_REASON_RING_ICE_CAVE",
	&"THREAT_REASON_RING_IN_WATER",
	&"THREAT_REASON_RING_SEABED",
	&"THREAT_REASON_RING_SEALED_DOME",
]
## Terrain reasons for Environmental, indexed by WorldDef.Terrain: [key, level].
const _TERRAIN: Array = [
	[&"", 0],
	[&"THREAT_REASON_BROKEN_GROUND", 1],
	[&"THREAT_REASON_MOUNTAINS", 2],
	[&"THREAT_REASON_MARSH", 1],
	[&"THREAT_REASON_ICE", 1],
	[&"THREAT_REASON_DUNES", 1],
]


## The reasons for [param facts]' single threat, in a fixed order; THREAT_REASON_NONE alone when
## nothing on the world is dangerous.
static func of(facts: WorldFacts) -> Array[StringName]:
	var reasons: Array[StringName] = []
	if facts.is_guarded:
		reasons.append(&"THREAT_REASON_GUARDED")
	if facts.life == WorldDef.Life.ANIMALS:
		reasons.append(&"THREAT_REASON_ANIMALS")
	if facts.life == WorldDef.Life.PEOPLE:
		reasons.append(&"THREAT_REASON_PEOPLE")
	if facts.biohazard >= WorldDef.Biohazard.LOW:
		reasons.append(&"THREAT_REASON_BIOHAZARD")
	if facts.atmosphere == WorldDef.Atmosphere.TOXIC:
		reasons.append(&"THREAT_REASON_TOXIC_AIR")
	if facts.radiation != WorldDef.Radiation.NORMAL:
		reasons.append(&"THREAT_REASON_RADIATION")
	if facts.temperature_c <= COLD_LIMIT_C or facts.temperature_c >= HOT_LIMIT_C:
		reasons.append(&"THREAT_REASON_TEMPERATURE")
	if reasons.is_empty():
		reasons.append(&"THREAT_REASON_NONE")
	return reasons


## Each reason of [param category] on [param facts] with the level it sets
## (ThreatRules.Level), in a fixed order. Check categories hold only reasons of Low or more;
## OPERATIONAL also holds notes at NONE (a water supply, an ordinary day).
static func findings(
	facts: WorldFacts, category: ThreatRules.Category
) -> Dictionary[StringName, int]:
	match category:
		ThreatRules.Category.ENVIRONMENTAL:
			return _environmental(facts)
		ThreatRules.Category.BIOLOGICAL:
			return _biological(facts)
		ThreatRules.Category.HOSTILE:
			return _hostile(facts)
		ThreatRules.Category.TECHNOLOGICAL:
			return _technological(facts)
		ThreatRules.Category.ANOMALOUS:
			return _anomalous(facts)
		ThreatRules.Category.INHABITANTS:
			return _inhabitants(facts)
	return _operational(facts)


## Cold, heat, air, radiation, terrain, a Ring site that needs climbing, weather and gravity.
static func _environmental(facts: WorldFacts) -> Dictionary[StringName, int]:
	var found: Dictionary[StringName, int] = {}
	_add_temperature(found, facts)
	match facts.atmosphere:
		WorldDef.Atmosphere.TOXIC:
			found[&"THREAT_REASON_TOXIC_AIR"] = _L.MODERATE
		WorldDef.Atmosphere.THIN:
			found[&"THREAT_REASON_THIN_AIR"] = _L.LOW
		WorldDef.Atmosphere.NONE:
			found[&"THREAT_REASON_NO_AIR"] = _L.LOW
	if facts.radiation == WorldDef.Radiation.RAISED:
		found[&"THREAT_REASON_RADIATION"] = _L.LOW
	elif facts.radiation == WorldDef.Radiation.HIGH:
		found[&"THREAT_REASON_HIGH_RADIATION"] = _L.HIGH
	var terrain: Array = _TERRAIN[facts.terrain]
	var terrain_key: StringName = terrain[0]
	var terrain_level: int = terrain[1]
	_add(found, terrain_key, terrain_level)
	_add(found, _RING_KEYS[facts.ring_site], _RING_ENVIRONMENTAL[facts.ring_site])
	if facts.weather == WorldDef.Weather.STORMS:
		found[&"THREAT_REASON_STORMS"] = _L.LOW
	elif facts.weather == WorldDef.Weather.EXTREMES:
		found[&"THREAT_REASON_EXTREME_WEATHER"] = _L.MODERATE
	_add(found, &"THREAT_REASON_GRAVITY", gravity_level(facts.gravity_percent))
	return found


## Biohazard (severe: High in dense, humid growth, else Moderate), dense growth (spores, Moderate,
## where a biohazard meets a tropical climate or standing water), standing water, and swamp gas
## (High under a green or ochre haze). Humid: standing water or a tropical climate.
static func _biological(facts: WorldFacts) -> Dictionary[StringName, int]:
	var found: Dictionary[StringName, int] = {}
	var is_humid: bool = (
		facts.water == WorldDef.Water.STANDING or facts.climate == WorldDef.Climate.TROPICAL
	)
	var is_dense: bool = facts.plants == WorldDef.Plants.DENSE
	if facts.biohazard == WorldDef.Biohazard.HIGH:
		var is_rife: bool = is_dense and is_humid
		found[&"THREAT_REASON_SEVERE_BIOHAZARD"] = _L.HIGH if is_rife else _L.MODERATE
	elif facts.biohazard == WorldDef.Biohazard.LOW:
		found[&"THREAT_REASON_BIOHAZARD"] = _L.LOW
	if is_dense:
		if facts.biohazard >= WorldDef.Biohazard.LOW and is_humid:
			found[&"THREAT_REASON_SPORES"] = _L.MODERATE
		else:
			found[&"THREAT_REASON_DENSE_PLANTS"] = _L.LOW
	if facts.water == WorldDef.Water.STANDING:
		found[&"THREAT_REASON_STANDING_WATER"] = _L.LOW
	var is_hazy: bool = has_haze(facts)
	if facts.swamp_gas:
		found[&"THREAT_REASON_SWAMP_GAS"] = _L.HIGH if is_hazy else _L.MODERATE
	elif is_hazy:
		found[&"THREAT_REASON_HAZE"] = _L.LOW
	return found


## Armed guards at the Ring, and animals: signs or animals Low, large ones Moderate.
static func _hostile(facts: WorldFacts) -> Dictionary[StringName, int]:
	var found: Dictionary[StringName, int] = {}
	if facts.is_guarded:
		found[&"THREAT_REASON_GUARDED"] = _L.HIGH
	match facts.animals:
		WorldDef.Animals.SIGNS:
			found[&"THREAT_REASON_ANIMAL_SIGNS"] = _L.LOW
		WorldDef.Animals.PRESENT:
			found[&"THREAT_REASON_ANIMALS_PRESENT"] = _L.LOW
		WorldDef.Animals.LARGE:
			found[&"THREAT_REASON_ANIMALS"] = _L.MODERATE
	return found


## Old stonework (Low), a whole ruined complex (Moderate), and works with energy still in them
## (a live mechanism: Low with moderate energy potential, High with high).
static func _technological(facts: WorldFacts) -> Dictionary[StringName, int]:
	var found: Dictionary[StringName, int] = {}
	var has_works: bool = (
		facts.structures in [WorldDef.Structures.RUINS, WorldDef.Structures.WORKED_STONE]
	)
	if has_works:
		found[&"THREAT_REASON_STONEWORK"] = _L.LOW
	if facts.location_type == WorldDef.LocationType.RUINS:
		found[&"THREAT_REASON_RUIN_COMPLEX"] = _L.MODERATE
		has_works = true
	if has_works and facts.energy_potential >= WorldDef.Amount.MODERATE:
		var is_high: bool = facts.energy_potential == WorldDef.Amount.HIGH
		found[&"THREAT_REASON_LIVE_MECHANISM"] = _L.HIGH if is_high else _L.LOW
	return found


## A faint anomaly Low; a strong one Moderate, High where radiation is high too.
static func _anomalous(facts: WorldFacts) -> Dictionary[StringName, int]:
	var found: Dictionary[StringName, int] = {}
	if facts.anomaly == WorldDef.Anomaly.FAINT:
		found[&"THREAT_REASON_ANOMALY_FAINT"] = _L.LOW
	elif facts.anomaly == WorldDef.Anomaly.STRONG:
		var is_high: bool = facts.radiation == WorldDef.Radiation.HIGH
		found[&"THREAT_REASON_ANOMALY_STRONG"] = _L.HIGH if is_high else _L.MODERATE
	return found


## The Ring site (getting in and out), the water supply (none: Low; any: a note at NONE),
## gravity and a day far from Earth's.
static func _operational(facts: WorldFacts) -> Dictionary[StringName, int]:
	var found: Dictionary[StringName, int] = {}
	_add(found, _RING_KEYS[facts.ring_site], _RING_OPERATIONAL[facts.ring_site])
	if facts.water == WorldDef.Water.NONE:
		found[&"THREAT_REASON_NO_WATER"] = _L.LOW
	else:
		found[&"THREAT_REASON_WATER_SUPPLY"] = _L.NONE
	_add(found, &"THREAT_REASON_GRAVITY", gravity_level(facts.gravity_percent))
	if facts.day_length_hours <= DAY_SHORT_HOURS:
		found[&"THREAT_REASON_SHORT_DAY"] = _L.LOW
	elif facts.day_length_hours >= DAY_LONG_HOURS:
		found[&"THREAT_REASON_LONG_DAY"] = _L.LOW
	return found


## People: Low until their temperament is a fact of the world.
static func _inhabitants(facts: WorldFacts) -> Dictionary[StringName, int]:
	var found: Dictionary[StringName, int] = {}
	if facts.life == WorldDef.Life.PEOPLE:
		found[&"THREAT_REASON_PEOPLE"] = _L.LOW
	return found


## True when the air shows a green or ochre haze: such a sky, or toxic air.
static func has_haze(facts: WorldFacts) -> bool:
	return (
		facts.sky in [WorldDef.SkyColour.GREEN, WorldDef.SkyColour.OCHRE]
		or facts.atmosphere == WorldDef.Atmosphere.TOXIC
	)


## The level a gravity of [param percent] of Earth's sets: NONE near 100, LOW from
## GRAVITY_LOW_OFF away, MODERATE from GRAVITY_MODERATE_OFF away.
static func gravity_level(percent: int) -> ThreatRules.Level:
	var off: int = absi(percent - 100)
	if off >= GRAVITY_MODERATE_OFF:
		return _L.MODERATE
	if off >= GRAVITY_LOW_OFF:
		return _L.LOW
	return _L.NONE


static func _add_temperature(found: Dictionary[StringName, int], facts: WorldFacts) -> void:
	var average: int = facts.temperature_c
	var is_suited: bool = facts.atmosphere == WorldDef.Atmosphere.NONE
	if average <= COLD_EXTREME_C:
		found[&"THREAT_REASON_EXTREME_COLD"] = _L.HIGH
	elif average <= COLD_MODERATE_C and is_suited:
		found[&"THREAT_REASON_COLD"] = _L.LOW
	elif average <= COLD_MODERATE_C:
		found[&"THREAT_REASON_HARSH_COLD"] = _L.MODERATE
	elif average <= COLD_LOW_C or facts.temperature_coldest_c <= COLD_HARSH_C:
		found[&"THREAT_REASON_COLD"] = _L.LOW
	if average >= HEAT_EXTREME_C:
		found[&"THREAT_REASON_EXTREME_HEAT"] = _L.HIGH
	elif average >= HEAT_HARSH_C and is_suited:
		found[&"THREAT_REASON_HEAT"] = _L.LOW
	elif average >= HEAT_HARSH_C:
		found[&"THREAT_REASON_HARSH_HEAT"] = _L.MODERATE
	elif average >= HEAT_LOW_C or facts.temperature_hottest_c >= HEAT_HARSH_C:
		found[&"THREAT_REASON_HEAT"] = _L.LOW


static func _add(found: Dictionary[StringName, int], key: StringName, level: int) -> void:
	if level > _L.NONE and not key.is_empty():
		found[key] = level
