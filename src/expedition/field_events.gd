class_name FieldEvents
extends RefCounted
## The pool of field events by threat category (docs/content/location-record.md section 3) and
## the draw of a day's event: a category the world really has (level above None, with an event
## that fits) is picked weighted by its level, then one of its fitting events at even odds. A
## world where nothing fits gets a mild event (FieldEventDef.is_mild). Every event fits any
## purpose. Inhabitants has no event yet (no people have been found).
## Bible: docs/content/location-record.md section 3; m3-beyond-the-ring.md section 4

## Text parts every event has.
const TEXT_PARTS: Array[String] = ["TITLE", "SUCCESS", "FAILURE", "REASON"]

const _C := ThreatRules.Category
const _S := FieldEventDef.Setback
const _COLD: Array[StringName] = [
	&"THREAT_REASON_ICE",
	&"THREAT_REASON_COLD",
	&"THREAT_REASON_HARSH_COLD",
	&"THREAT_REASON_EXTREME_COLD",
]
const _HEAT_AND_WIND: Array[StringName] = [
	&"THREAT_REASON_DUNES",
	&"THREAT_REASON_HEAT",
	&"THREAT_REASON_HARSH_HEAT",
	&"THREAT_REASON_EXTREME_HEAT",
	&"THREAT_REASON_EXTREME_WEATHER",
]
const _ANIMALS: Array[StringName] = [&"THREAT_REASON_ANIMALS", &"THREAT_REASON_ANIMALS_PRESENT"]
const _BIOHAZARD: Array[StringName] = [
	&"THREAT_REASON_BIOHAZARD", &"THREAT_REASON_SEVERE_BIOHAZARD"
]

static var _all: Array[FieldEventDef] = []


## Every event, in pool order.
static func all() -> Array[FieldEventDef]:
	if _all.is_empty():
		_all = _build()
	return _all


## The event with [param event_id], or null.
static func find(event_id: StringName) -> FieldEventDef:
	for def: FieldEventDef in all():
		if def.id == event_id:
			return def
	return null


## The events that can happen on a trip of [param purpose] (an ExpeditionState.Purpose) on
## a world of [param facts], in pool order: those that fit, or the mild ones when none does.
static func pool(purpose: int, facts: WorldFacts) -> Array[FieldEventDef]:
	var fitting: Array[FieldEventDef] = all().filter(
		func(def: FieldEventDef) -> bool: return def.fits(purpose, facts)
	)
	if not fitting.is_empty():
		return fitting
	return all().filter(func(def: FieldEventDef) -> bool: return def.is_mild())


## Draws one event of pool() with [param rng]: a category weighted by its level on [param facts],
## then one of its events. Null only if the pool is empty.
static func draw(purpose: int, facts: WorldFacts, rng: RandomNumberGenerator) -> FieldEventDef:
	var fitting: Array[FieldEventDef] = pool(purpose, facts)
	if fitting.is_empty():
		return null
	var by_category: Dictionary[int, Array] = {}
	for def: FieldEventDef in fitting:
		if not by_category.has(def.category):
			by_category[def.category] = []
		by_category[def.category].append(def)
	var categories: Array[int] = []
	var weights: PackedFloat32Array = PackedFloat32Array()
	for category: int in by_category:
		categories.append(category)
		var level: int = ThreatRules.level_of(facts, category as ThreatRules.Category)
		weights.append(maxf(1.0, float(level)))
	var picked: Array = by_category[categories[rng.rand_weighted(weights)]]
	return picked[rng.randi_range(0, picked.size() - 1)]


static func _build() -> Array[FieldEventDef]:
	var e := FieldEventDef
	return [
		e.create(&"rough_going", _C.ENVIRONMENTAL, 0, _S.WASTED),
		_needs(e.create(&"dust_front", _C.ENVIRONMENTAL, 0, _S.WASTED), _HEAT_AND_WIND),
		_needs(
			e.create(&"loose_scree", _C.ENVIRONMENTAL, 1, _S.LIGHT),
			[
				&"THREAT_REASON_BROKEN_GROUND",
				&"THREAT_REASON_MOUNTAINS",
				&"THREAT_REASON_RING_LEDGE"
			]
		),
		_needs(e.create(&"whiteout", _C.ENVIRONMENTAL, 1, _S.WASTED), _COLD),
		_needs(e.create(&"thin_ice", _C.ENVIRONMENTAL, 2, _S.LIGHT), _COLD),
		_needs(
			e.create(&"bad_air", _C.ENVIRONMENTAL, 1, _S.LIGHT),
			[&"THREAT_REASON_TOXIC_AIR", &"THREAT_REASON_THIN_AIR", &"THREAT_REASON_NO_AIR"]
		),
		_needs(
			e.create(&"spore_bloom", _C.BIOLOGICAL, 1, _S.LIGHT),
			[&"THREAT_REASON_SPORES", &"THREAT_REASON_DENSE_PLANTS", &"THREAT_REASON_SWAMP_GAS"]
		),
		_needs(
			e.create(&"tainted_water", _C.BIOLOGICAL, 1, _S.LIGHT),
			[&"THREAT_REASON_STANDING_WATER", &"THREAT_REASON_SEVERE_BIOHAZARD"]
		),
		_needs(e.create(&"fever", _C.BIOLOGICAL, 2, _S.LIGHT), _BIOHAZARD),
		e.create(&"camp_raid", _C.HOSTILE, 1, _S.WASTED),
		_needs(e.create(&"stampede", _C.HOSTILE, 2, _S.LIGHT), _ANIMALS),
		_needs(e.create(&"stalkers", _C.HOSTILE, 3, _S.SERIOUS), _ANIMALS),
		_needs(e.create(&"watchers", _C.HOSTILE, 3, _S.MISSED), [&"THREAT_REASON_GUARDED"]),
		e.create(&"sealed_door", _C.TECHNOLOGICAL, 1, _S.WASTED),
		_needs(
			e.create(&"live_mechanism", _C.TECHNOLOGICAL, 2, _S.LIGHT),
			[&"THREAT_REASON_LIVE_MECHANISM"]
		),
		_needs(
			e.create(&"buried_chamber", _C.TECHNOLOGICAL, 3, _S.SERIOUS),
			[&"THREAT_REASON_STONEWORK", &"THREAT_REASON_RUIN_COMPLEX"]
		),
		e.create(&"false_bearings", _C.ANOMALOUS, 1, _S.WASTED),
		e.create(&"signal_ghost", _C.ANOMALOUS, 2, _S.WASTED),
		_needs(
			e.create(&"time_slip", _C.ANOMALOUS, 2, _S.MISSED), [&"THREAT_REASON_ANOMALY_STRONG"]
		),
	]


static func _needs(def: FieldEventDef, needs: Array[StringName]) -> FieldEventDef:
	def.needs.assign(needs)
	return def
