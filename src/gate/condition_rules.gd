class_name ConditionRules
extends RefCounted
## The conditions of a location (act1-locations.md section 3) from its true facts: for cold,
## heat, air, radiation, terrain (the Ring site) and biohazard, a band Normal, Harsh, Extreme or
## Beyond, and the kit that covers it. Cold is Harsh at a coldest of COLD_HARSH_AT_C or below and
## Extreme at COLD_EXTREME_AT_C; heat Harsh at a hottest of HEAT_HARSH_AT_C or above and Extreme
## at HEAT_EXTREME_AT_C; thin air or swamp gas is Harsh, toxic or no air Extreme; raised
## radiation Harsh, high Extreme; a Ring on a ledge or in the canopy is Extreme terrain, on the
## seabed or under a sealed dome Beyond (a Ring standing in water stays Normal); a HIGH
## biohazard is Extreme. A kit in the loadout lowers its band by one: Extreme to Harsh, Harsh to
## Normal; an Extreme kit also covers the Harsh band of its condition. Beyond has no kit. Pure
## static; facts are derived, never saved.
## Bible: docs/content/act1-locations.md section 3 (conditions, kits)

const _C := KitDef.Condition
const _BAND := KitDef.Band

## Coldest temperature (°C) at or below which cold is Harsh, and Extreme.
const COLD_HARSH_AT_C: int = -25
const COLD_EXTREME_AT_C: int = -70
## Hottest temperature (°C) at or above which heat is Harsh, and Extreme.
const HEAT_HARSH_AT_C: int = 45
const HEAT_EXTREME_AT_C: int = 70

## The kit ids (data/kits/).
const COLD_WEATHER_GEAR: StringName = &"kit_cold_weather_gear"
const DESERT_GEAR: StringName = &"kit_desert_gear"
const REBREATHERS: StringName = &"kit_rebreathers"
const DOSIMETRY: StringName = &"kit_dosimetry"
const CLIMBING_RIG: StringName = &"kit_climbing_rig"
const COOLED_SUITS: StringName = &"kit_cooled_suits"
const ARCTIC_HABITAT: StringName = &"kit_arctic_habitat"
const RADIATION_SUITS: StringName = &"kit_radiation_suits"
const SEALED_SUITS: StringName = &"kit_sealed_suits"

## The kit covering each condition's [Harsh, Extreme] band, indexed by KitDef.Condition; &""
## where no band of that kind exists (terrain and biohazard have no Harsh band).
const KITS: Array = [
	[COLD_WEATHER_GEAR, ARCTIC_HABITAT],
	[DESERT_GEAR, COOLED_SUITS],
	[REBREATHERS, SEALED_SUITS],
	[DOSIMETRY, RADIATION_SUITS],
	[&"", CLIMBING_RIG],
	[&"", SEALED_SUITS],
]
## The World Report fact a record shows each condition by, indexed by KitDef.Condition.
const FACTS: Array[WorldReport.Fact] = [
	WorldReport.Fact.TEMPERATURE_EXTREMES,
	WorldReport.Fact.TEMPERATURE_EXTREMES,
	WorldReport.Fact.ATMOSPHERE,
	WorldReport.Fact.RADIATION,
	WorldReport.Fact.RING_SITE,
	WorldReport.Fact.BIOHAZARD,
]
## Ring sites that need a climbing rig, and those beyond any team.
const CLIMB_SITES: Array[WorldDef.RingSite] = [WorldDef.RingSite.LEDGE, WorldDef.RingSite.CANOPY]
const BEYOND_SITES: Array[WorldDef.RingSite] = [
	WorldDef.RingSite.SEABED, WorldDef.RingSite.SEALED_DOME
]


## The true band of [param condition] at the world of [param facts].
static func band(facts: WorldFacts, condition: KitDef.Condition) -> KitDef.Band:
	match condition:
		_C.COLD:
			return _scale(-facts.temperature_coldest_c, -COLD_HARSH_AT_C, -COLD_EXTREME_AT_C)
		_C.HEAT:
			return _scale(facts.temperature_hottest_c, HEAT_HARSH_AT_C, HEAT_EXTREME_AT_C)
		_C.AIR:
			return _air(facts)
		_C.RADIATION:
			return _scale(facts.radiation, WorldDef.Radiation.RAISED, WorldDef.Radiation.HIGH)
		_C.TERRAIN:
			return _terrain(facts.ring_site)
		_C.BIOHAZARD:
			if facts.biohazard == WorldDef.Biohazard.HIGH:
				return _BAND.EXTREME
	return _BAND.NORMAL


## The true band of every condition of [param facts], indexed by KitDef.Condition.
static func bands(facts: WorldFacts) -> Array[KitDef.Band]:
	var found: Array[KitDef.Band] = []
	for condition: int in KitDef.Condition.size():
		found.append(band(facts, condition as KitDef.Condition))
	return found


## The worst band of any condition of [param facts].
static func worst_band(facts: WorldFacts) -> KitDef.Band:
	var worst: KitDef.Band = _BAND.NORMAL
	for each: KitDef.Band in bands(facts):
		worst = maxi(worst, each) as KitDef.Band
	return worst


## The kit that covers [param at_band] of [param condition]; &"" for Normal, Beyond and a band
## the condition never has.
static func kit_for(condition: KitDef.Condition, at_band: KitDef.Band) -> StringName:
	if at_band != _BAND.HARSH and at_band != _BAND.EXTREME:
		return &""
	var pair: Array = KITS[condition]
	return pair[at_band - _BAND.HARSH]


## The band of [param condition] at the world of [param facts] for a team carrying the kits
## [param loadout]: one band lower when a kit covers it (the Extreme kit also covers Harsh).
static func effective_band(
	facts: WorldFacts, condition: KitDef.Condition, loadout: Array[StringName]
) -> KitDef.Band:
	var true_band: KitDef.Band = band(facts, condition)
	if true_band != _BAND.HARSH and true_band != _BAND.EXTREME:
		return true_band
	var covering: Array[StringName] = [kit_for(condition, true_band)]
	if true_band == _BAND.HARSH:
		covering.append(kit_for(condition, _BAND.EXTREME))
	for kit: StringName in covering:
		if not kit.is_empty() and loadout.has(kit):
			return (true_band - 1) as KitDef.Band
	return true_band


## The band of [param condition] as [param report] shows it for [param facts]: the true band
## once the fact behind it (FACTS) is known, at least Estimated; -1 while it is unknown. An
## average temperature that is Harsh by itself (the Drone reads it) shows the cold or the heat too:
## the extremes can only be worse (owner playtest 2026-12-27).
static func shown_band(facts: WorldFacts, report: WorldReport, condition: KitDef.Condition) -> int:
	if report == null:
		return -1
	if report.confidence_of(FACTS[condition]) >= WorldReport.Confidence.POOR:
		return band(facts, condition)
	return band(facts, condition) if _average_shows(facts, report, condition) else -1


static func _average_shows(
	facts: WorldFacts, report: WorldReport, condition: KitDef.Condition
) -> bool:
	if report.confidence_of(WorldReport.Fact.TEMPERATURE) < WorldReport.Confidence.POOR:
		return false
	match condition:
		_C.COLD:
			return facts.temperature_c <= COLD_HARSH_AT_C
		_C.HEAT:
			return facts.temperature_c >= HEAT_HARSH_AT_C
	return false


## True when some world record of [param state] shows [param condition] at [param at_band] or
## worse, up to Extreme (a Beyond band shows no kit's condition): the "Shows when" of the kits.
static func record_shows(
	state: GameState, condition: KitDef.Condition, at_band: KitDef.Band
) -> bool:
	for world_id: StringName in state.worlds.reports:
		var report: WorldReport = state.worlds.reports[world_id]
		var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
		if facts == null:
			continue
		var shown: int = shown_band(facts, report, condition)
		if shown >= at_band and shown <= _BAND.EXTREME:
			return true
	return false


## HARSH from [param harsh_at], EXTREME from [param extreme_at], else NORMAL.
static func _scale(value: int, harsh_at: int, extreme_at: int) -> KitDef.Band:
	if value >= extreme_at:
		return _BAND.EXTREME
	if value >= harsh_at:
		return _BAND.HARSH
	return _BAND.NORMAL


static func _air(facts: WorldFacts) -> KitDef.Band:
	if (
		facts.atmosphere == WorldDef.Atmosphere.NONE
		or facts.atmosphere == WorldDef.Atmosphere.TOXIC
	):
		return _BAND.EXTREME
	if facts.atmosphere == WorldDef.Atmosphere.THIN or facts.swamp_gas:
		return _BAND.HARSH
	return _BAND.NORMAL


static func _terrain(site: WorldDef.RingSite) -> KitDef.Band:
	if site in BEYOND_SITES:
		return _BAND.BEYOND
	if site in CLIMB_SITES:
		return _BAND.EXTREME
	return _BAND.NORMAL
