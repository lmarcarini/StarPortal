class_name RecordValues
extends RefCounted
## The true value of each location record field as words ("frozen", "standing water", "0.92 g",
## "-41 to -12 °C"), and how the record shows it at the base's knowledge: "—" while Unknown, the
## value marked "(from photo)" when the Drone's photo Estimated it ("(estimated)" for a module's
## hint), and the plain value once Measured or Confirmed. A field the true facts do not hold yet
## (star system, landmarks: later cards) shows a fixed word. Callers check the knowledge first:
## nothing here hides a value. Translated with the TranslationServer so it stays static.
## Bible: docs/content/location-record.md section 2 (four states of knowledge) and section 5
## (the record, consolidated)

## Shown for an Unknown field.
const UNKNOWN_TEXT: String = "—"

const _F := WorldReport.Fact
## Value keys of the enum fields, indexed by their WorldDef enum value.
const _ENUM_KEYS: Dictionary = {
	_F.LOCATION_TYPE:
	[&"RECORD_TYPE_PLANET", &"RECORD_TYPE_MOON", &"RECORD_TYPE_OUTPOST", &"RECORD_TYPE_RUINS"],
	_F.CLIMATE:
	[
		&"RECORD_CLIMATE_FROZEN",
		&"RECORD_CLIMATE_ARID",
		&"RECORD_CLIMATE_TEMPERATE",
		&"RECORD_CLIMATE_TROPICAL",
		&"RECORD_CLIMATE_TOXIC",
	],
	_F.TERRAIN:
	[
		&"RECORD_TERRAIN_FLAT",
		&"RECORD_TERRAIN_BROKEN",
		&"RECORD_TERRAIN_MOUNTAINOUS",
		&"RECORD_TERRAIN_MARSH",
		&"RECORD_TERRAIN_ICE",
		&"RECORD_TERRAIN_DUNES",
	],
	_F.WEATHER: [&"RECORD_WEATHER_CALM", &"RECORD_WEATHER_STORMS", &"RECORD_WEATHER_EXTREMES"],
	_F.WATER:
	[
		&"RECORD_WATER_NONE",
		&"RECORD_WATER_STANDING",
		&"RECORD_WATER_RIVERS",
		&"RECORD_WATER_LAKE",
		&"RECORD_WATER_SEA",
	],
	_F.PLANTS: [&"RECORD_PLANTS_NONE", &"RECORD_PLANTS_SPARSE", &"RECORD_PLANTS_DENSE"],
	_F.ANIMALS:
	[
		&"RECORD_ANIMALS_NONE",
		&"RECORD_ANIMALS_SIGNS",
		&"RECORD_ANIMALS_PRESENT",
		&"RECORD_ANIMALS_LARGE",
	],
	_F.RING_SITE:
	[
		&"RECORD_RING_SITE_OPEN",
		&"RECORD_RING_SITE_LEDGE",
		&"RECORD_RING_SITE_HALF_BURIED",
		&"RECORD_RING_SITE_CANOPY",
		&"RECORD_RING_SITE_ICE_CAVE",
		&"RECORD_RING_SITE_IN_WATER",
		&"RECORD_RING_SITE_SEABED",
		&"RECORD_RING_SITE_SEALED_DOME",
	],
	_F.ATMOSPHERE:
	[
		&"WORLD_ATMOSPHERE_NONE",
		&"WORLD_ATMOSPHERE_THIN",
		&"WORLD_ATMOSPHERE_BREATHABLE",
		&"WORLD_ATMOSPHERE_TOXIC",
	],
	_F.RADIATION: [&"WORLD_RADIATION_NORMAL", &"WORLD_RADIATION_RAISED", &"WORLD_RADIATION_HIGH"],
	_F.BIOHAZARD:
	[
		&"WORLD_VALUE_UNKNOWN",
		&"WORLD_BIOHAZARD_NONE",
		&"WORLD_BIOHAZARD_LOW",
		&"WORLD_BIOHAZARD_HIGH"
	],
	_F.LIFE:
	[
		&"WORLD_VALUE_UNKNOWN",
		&"WORLD_LIFE_NONE",
		&"WORLD_LIFE_PLANTS",
		&"WORLD_LIFE_ANIMALS",
		&"WORLD_LIFE_PEOPLE",
	],
	_F.STRUCTURES:
	[
		&"WORLD_VALUE_UNKNOWN",
		&"WORLD_STRUCTURES_NONE",
		&"WORLD_STRUCTURES_RUINS",
		&"WORLD_STRUCTURES_WORKED_STONE",
		&"WORLD_STRUCTURES_SETTLEMENT",
	],
}
## Amount keys (minerals, rare materials, energy potential), indexed by WorldDef.Amount.
const _AMOUNT_KEYS: Array[StringName] = [
	&"RECORD_AMOUNT_NONE", &"RECORD_AMOUNT_LOW", &"RECORD_AMOUNT_MODERATE", &"RECORD_AMOUNT_HIGH"
]


## How the record shows [param fact] of [param facts] at [param confidence]: "—" at NONE, the
## value with "(from photo)" at POOR when [param from_photo] (else "(estimated)"), the plain
## value at FAIR and GOOD.
static func shown(
	facts: WorldFacts,
	fact: WorldReport.Fact,
	confidence: WorldReport.Confidence,
	from_photo: bool = true
) -> String:
	if confidence == WorldReport.Confidence.NONE:
		return UNKNOWN_TEXT
	var value: String = true_value(facts, fact)
	if confidence != WorldReport.Confidence.POOR:
		return value
	var key: StringName = &"RECORD_VALUE_FROM_PHOTO" if from_photo else &"RECORD_VALUE_ESTIMATED"
	return _tr(key).format({"value": value})


## The true value of [param fact] of [param facts], in words.
static func true_value(facts: WorldFacts, fact: WorldReport.Fact) -> String:
	if _ENUM_KEYS.has(fact):
		var keys: Array = _ENUM_KEYS[fact]
		var index: int = clampi(_enum_value(facts, fact), 0, keys.size() - 1)
		var key: StringName = keys[index]
		return _tr(key)
	match fact:
		_F.MINERALS:
			return _tr(_AMOUNT_KEYS[facts.minerals])
		_F.RARE_MATERIAL:
			return _tr(_AMOUNT_KEYS[facts.rare_material])
		_F.ENERGY_POTENTIAL:
			return _tr(_AMOUNT_KEYS[facts.energy_potential])
		_F.TEMPERATURE:
			return _tr(&"WORLD_TEMPERATURE").format({"value": facts.temperature_c})
		_F.TEMPERATURE_EXTREMES:
			return _tr(&"RECORD_TEMPERATURE_RANGE").format(
				{"cold": facts.temperature_coldest_c, "hot": facts.temperature_hottest_c}
			)
		_F.GRAVITY:
			return _tr(&"RECORD_GRAVITY").format(
				{"value": "%.2f" % (facts.gravity_percent / 100.0)}
			)
		_F.DAY_LENGTH:
			return _tr(&"RECORD_DAY_LENGTH").format({"hours": facts.day_length_hours})
	return _derived_value(facts, fact)


## Fields the facts hold no value for yet, worded from what they do hold.
static func _derived_value(facts: WorldFacts, fact: WorldReport.Fact) -> String:
	match fact:
		_F.STAR_SYSTEM:
			return _tr(&"RECORD_STAR_UNIDENTIFIED")
		_F.LANDMARKS:
			return _tr(&"RECORD_VALUE_NOTED")
		_F.INSCRIPTIONS:
			return _present(has_inscriptions(facts))
		_F.BIOLOGICAL_RESOURCES:
			return _present(
				facts.plants != WorldDef.Plants.NONE or facts.animals != WorldDef.Animals.NONE
			)
		_F.WORKABLE:
			var workable: bool = facts.minerals != WorldDef.Amount.NONE
			return _tr(&"RECORD_VALUE_YES" if workable else &"RECORD_VALUE_NO")
		_F.INHABITANTS:
			if facts.life == WorldDef.Life.PEOPLE:
				return _tr(&"RECORD_VALUE_PRESENT")
			return _tr(&"RECORD_INHABITANTS_NONE")
	return UNKNOWN_TEXT


## True when [param facts] hold carvings or cut stone that could bear inscriptions.
static func has_inscriptions(facts: WorldFacts) -> bool:
	return (
		facts.structures in [WorldDef.Structures.RUINS, WorldDef.Structures.WORKED_STONE]
		or facts.location_type == WorldDef.LocationType.RUINS
	)


static func _enum_value(facts: WorldFacts, fact: WorldReport.Fact) -> int:
	match fact:
		_F.LOCATION_TYPE:
			return facts.location_type
		_F.CLIMATE:
			return facts.climate
		_F.TERRAIN:
			return facts.terrain
		_F.WEATHER:
			return facts.weather
		_F.WATER:
			return facts.water
		_F.PLANTS:
			return facts.plants
		_F.ANIMALS:
			return facts.animals
		_F.RING_SITE:
			return facts.ring_site
		_F.ATMOSPHERE:
			return facts.atmosphere
		_F.RADIATION:
			return facts.radiation
		_F.BIOHAZARD:
			return facts.biohazard
		_F.LIFE:
			return facts.life
	return facts.structures


static func _present(is_present: bool) -> String:
	return _tr(&"RECORD_VALUE_PRESENT" if is_present else &"RECORD_VALUE_NONE")


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
