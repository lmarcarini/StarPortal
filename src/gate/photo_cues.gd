class_name PhotoCues
extends RefCounted
## What a photo of a world shows (the cue table of docs/content/location-record.md section 4,
## Step 2), and the Estimated range each threat category gets from it. cues_of() reads the true
## facts once; every estimate then follows from the list of cues alone, so a range never uses a
## fact the picture does not show, and any caller with a list of cues (the Drone's flight, a 3D
## photo) gets the same estimates. A category with no cue that raises or lowers it stays
## Unknown; armed guards at the Ring make Hostile High for certain. Each raising cue's bottom is
## a level its facts always set, so the true level is never below an estimate. The top can be
## passed only by causes this table leaves out (the measured temperature, gravity, and radiation,
## biohazard and power in old works, whose signs DroneHazardLayer draws for the player to
## read): the Drone's modules measure those. Pure static.
## Bible: docs/content/location-record.md section 4 (Step 2: photo cues and estimates)

## One thing a photo can show, in the cue table's order.
enum Cue {
	SNOW_ICE,  ## Snow, ice, frost.
	HEAT,  ## Dunes or heat haze (an average of ThreatReasons.HEAT_LOW_C or more).
	CRACKED_EARTH,  ## Cracked, dry earth: an arid world without dunes or heat haze.
	ROUGH_GROUND,  ## Cliffs, boulders, broken ground.
	FLAT_GROUND,  ## Flat open ground.
	STORM,  ## Dark storm sky, lightning, driven rain or snow.
	HAZE,  ## Green, ochre or murky haze.
	DENSE_PLANTS,  ## Dense forest, jungle, fungus.
	BARE_GROUND,  ## Bare rock, no plants.
	ANIMALS,  ## Animals, tracks, bones, nests.
	WATER,  ## Standing water, rivers, a lake or sea.
	RUINS,  ## Ruins, cut stone, carvings.
	ODD_LIGHTS,  ## Odd lights, aurora, shimmer, wrong shadows.
	RING_SITE,  ## The Ring on a ledge, half-buried, in water (anywhere but open ground).
	GUARDS,  ## Guards at the Ring.
	GIANT_PLANET,  ## A giant planet in the sky: the place is a moon.
}

const _C := ThreatRules.Category
const _L := ThreatRules.Level
## Per cue, the categories it raises and the range each gets: {category: [low, high]}.
const _RAISES: Dictionary = {
	Cue.SNOW_ICE: {_C.ENVIRONMENTAL: [_L.LOW, _L.HIGH]},
	Cue.HEAT: {_C.ENVIRONMENTAL: [_L.LOW, _L.HIGH]},
	Cue.CRACKED_EARTH: {_C.ENVIRONMENTAL: [_L.NONE, _L.MODERATE]},
	Cue.ROUGH_GROUND: {_C.ENVIRONMENTAL: [_L.LOW, _L.HIGH]},
	Cue.STORM: {_C.ENVIRONMENTAL: [_L.LOW, _L.MODERATE]},
	Cue.HAZE: {_C.ENVIRONMENTAL: [_L.NONE, _L.MODERATE], _C.BIOLOGICAL: [_L.LOW, _L.HIGH]},
	Cue.DENSE_PLANTS: {_C.BIOLOGICAL: [_L.LOW, _L.MODERATE], _C.HOSTILE: [_L.NONE, _L.LOW]},
	Cue.ANIMALS: {_C.HOSTILE: [_L.LOW, _L.MODERATE]},
	Cue.WATER: {_C.BIOLOGICAL: [_L.NONE, _L.LOW]},
	Cue.RUINS: {_C.TECHNOLOGICAL: [_L.LOW, _L.MODERATE]},
	Cue.ODD_LIGHTS: {_C.ANOMALOUS: [_L.LOW, _L.HIGH]},
	Cue.RING_SITE: {_C.OPERATIONAL: [_L.LOW, _L.HIGH], _C.ENVIRONMENTAL: [_L.NONE, _L.HIGH]},
}
## Per cue, the categories it lowers: alone it gives None–Low.
const _LOWERS: Dictionary = {
	Cue.FLAT_GROUND: [_C.ENVIRONMENTAL],
	Cue.BARE_GROUND: [_C.BIOLOGICAL, _C.HOSTILE],
	Cue.WATER: [_C.OPERATIONAL],
}
## Per lowering cue, the raising cues it counters: beside one of them it brings that cue's top
## down one step (never below its bottom). Flat ground tempers snow and heat (no scree, no
## crevasses); it does nothing to storms or haze, and bare ground or water counter nothing a
## photo can show beside them (tracks on bare rock, standing water, a Ring in the sea).
const _COUNTERS: Dictionary = {
	Cue.FLAT_GROUND: [Cue.SNOW_ICE, Cue.HEAT, Cue.CRACKED_EARTH],
}
## Per cue, the category it settles for certain at High.
const _CERTAIN_HIGH: Dictionary = {Cue.GUARDS: _C.HOSTILE}


## A category's level as a photo estimates it: unknown, or from [member low] to [member high].
class Estimate:
	extends RefCounted
	## The category estimated.
	var category: ThreatRules.Category = ThreatRules.Category.ENVIRONMENTAL
	## False when nothing in the photo bears on the category: shown as Unknown.
	var is_known: bool = false
	## The lowest level the photo allows.
	var low: ThreatRules.Level = ThreatRules.Level.NONE
	## The highest level the photo allows.
	var high: ThreatRules.Level = ThreatRules.Level.NONE
	## True when the photo settles the level (guards at the Ring).
	var is_certain: bool = false
	## The cues that bear on the category, in cue order.
	var cues: Array[Cue] = []


## The cues a photo of [param facts] shows, in cue order.
static func cues_of(facts: WorldFacts) -> Array[Cue]:
	var shown: Dictionary[Cue, bool] = {
		Cue.SNOW_ICE:
		(
			facts.climate == WorldDef.Climate.FROZEN
			or facts.terrain == WorldDef.Terrain.ICE
			or facts.ring_site == WorldDef.RingSite.ICE_CAVE
		),
		Cue.HEAT: _shows_heat(facts),
		Cue.CRACKED_EARTH: facts.climate == WorldDef.Climate.ARID and not _shows_heat(facts),
		Cue.ROUGH_GROUND: facts.terrain in [WorldDef.Terrain.BROKEN, WorldDef.Terrain.MOUNTAINOUS],
		Cue.FLAT_GROUND: facts.terrain == WorldDef.Terrain.FLAT,
		Cue.STORM: facts.weather != WorldDef.Weather.CALM,
		Cue.HAZE: ThreatReasons.has_haze(facts) or facts.swamp_gas,
		Cue.DENSE_PLANTS: facts.plants == WorldDef.Plants.DENSE,
		Cue.BARE_GROUND: facts.plants == WorldDef.Plants.NONE,
		Cue.ANIMALS: facts.animals != WorldDef.Animals.NONE,
		Cue.WATER: facts.water != WorldDef.Water.NONE,
		Cue.RUINS: _shows_ruins(facts),
		Cue.ODD_LIGHTS: facts.anomaly != WorldDef.Anomaly.NONE,
		Cue.RING_SITE: facts.ring_site != WorldDef.RingSite.OPEN,
		Cue.GUARDS: facts.is_guarded,
		Cue.GIANT_PLANET: facts.location_type == WorldDef.LocationType.MOON,
	}
	var cues: Array[Cue] = []
	for cue: Cue in shown:
		if shown[cue]:
			cues.append(cue)
	return cues


## The estimate of [param category] from the photo cues [param cues].
static func estimate(cues: Array[Cue], category: ThreatRules.Category) -> Estimate:
	var result := Estimate.new()
	result.category = category
	var raises: Array[Array] = []
	var is_lowered: bool = false
	for cue: Cue in cues:
		var bears: bool = false
		if _CERTAIN_HIGH.get(cue, -1) == category:
			result.is_certain = true
			bears = true
		var raised: Dictionary = _RAISES.get(cue, {})
		if raised.has(category):
			var bounds: Array = raised[category]
			raises.append(_countered(bounds, cue, cues))
			bears = true
		var lowered: Array = _LOWERS.get(cue, [])
		if lowered.has(category):
			is_lowered = true
			bears = true
		if bears:
			result.cues.append(cue)
	result.is_known = not result.cues.is_empty()
	_set_range(result, raises, is_lowered)
	return result


## The estimates of the categories a photo with [param cues] informs the player about: the
## visible check categories (ThreatRules.visible_categories with [param people_found]), then
## OPERATIONAL.
static func estimates(cues: Array[Cue], people_found: bool) -> Array[Estimate]:
	var categories: Array[ThreatRules.Category] = ThreatRules.visible_categories(people_found)
	categories.append(ThreatRules.Category.OPERATIONAL)
	var result: Array[Estimate] = []
	for category: ThreatRules.Category in categories:
		result.append(estimate(cues, category))
	return result


static func _set_range(result: Estimate, raises: Array[Array], is_lowered: bool) -> void:
	if result.is_certain:
		result.low = _L.HIGH
		result.high = _L.HIGH
		return
	if raises.is_empty():
		result.high = _L.LOW if is_lowered else _L.NONE
		return
	var low: int = _L.NONE
	var high: int = _L.NONE
	for bounds: Array in raises:
		var bottom: int = bounds[0]
		var top: int = bounds[1]
		low = maxi(low, bottom)
		high = maxi(high, top)
	result.low = low as ThreatRules.Level
	result.high = high as ThreatRules.Level


## [param bounds] of the raising [param cue], its top one step lower (never below its bottom)
## when a cue in [param cues] counters it.
static func _countered(bounds: Array, cue: Cue, cues: Array[Cue]) -> Array:
	var bottom: int = bounds[0]
	var top: int = bounds[1]
	for other: Cue in cues:
		var countered: Array = _COUNTERS.get(other, [])
		if countered.has(cue):
			return [bottom, maxi(bottom, top - 1)]
	return [bottom, top]


static func _shows_heat(facts: WorldFacts) -> bool:
	return (
		facts.terrain == WorldDef.Terrain.DUNES or facts.temperature_c >= ThreatReasons.HEAT_LOW_C
	)


static func _shows_ruins(facts: WorldFacts) -> bool:
	return (
		facts.structures in [WorldDef.Structures.RUINS, WorldDef.Structures.WORKED_STONE]
		or facts.location_type == WorldDef.LocationType.RUINS
	)
