## Tests for the location record's hidden facts (M11-02): procedural worlds derive them from a
## stable hash, consistently with each other and without changing the older facts; authored
## worlds set every one; the report knows every record field by a saved name.
## Bible: docs/content/location-record.md sections 4 and 5,
## docs/content/act1-locations.md section 3 (conditions)
extends GdUnitTestSuite

const SAMPLE_SIZE: int = 3000
const B := WorldDef.Biome
const A := WorldDef.Atmosphere
const C := WorldDef.Climate


func _record_summary(facts: WorldFacts) -> Array:
	return [
		facts.location_type,
		facts.climate,
		facts.terrain,
		facts.weather,
		facts.water,
		facts.plants,
		facts.animals,
		facts.ring_site,
		facts.swamp_gas,
		facts.gravity_percent,
		facts.day_length_hours,
		facts.anomaly,
		facts.minerals,
		facts.rare_material,
		facts.energy_potential,
		facts.temperature_coldest_c,
		facts.temperature_hottest_c,
	]


## The same id always derives the same record facts.
func test_record_facts_are_deterministic() -> void:
	for index: int in 50:
		var id := StringName("world_%04d" % index)
		var first: Array = _record_summary(WorldFactRules.derive(id, false))
		assert_array(_record_summary(WorldFactRules.derive(id, true))).is_equal(first)


## Every derived world's facts agree with each other (no tropical ice, no swamp gas off marsh,
## temperatures in order) and every value of each fact a procedural world can have appears.
func test_derived_facts_are_consistent_and_varied() -> void:
	var seen: Dictionary[String, bool] = {}
	for index: int in SAMPLE_SIZE:
		var facts := WorldFactRules.derive(StringName("world_%05d" % index), false)
		var errors: Array[String] = WorldRecordFactRules.consistency_errors(facts)
		assert_array(errors).override_failure_message("%d: %s" % [index, errors]).is_empty()
		for entry: Array in [
			["climate", facts.climate],
			["terrain", facts.terrain],
			["weather", facts.weather],
			["water", facts.water],
			["plants", facts.plants],
			["animals", facts.animals],
			["site", facts.ring_site],
			["type", facts.location_type],
			["anomaly", facts.anomaly],
			["minerals", facts.minerals],
			["energy", facts.energy_potential],
			["gas", facts.swamp_gas],
		]:
			seen["%s:%s" % entry] = true
		assert_int(facts.gravity_percent).is_between(60, 140)
		assert_int(facts.day_length_hours).is_between(12, 60)
	_assert_all_seen(seen, "climate", WorldDef.Climate.size())
	_assert_all_seen(seen, "terrain", WorldDef.Terrain.size())
	_assert_all_seen(seen, "weather", WorldDef.Weather.size())
	_assert_all_seen(seen, "water", WorldDef.Water.size())
	_assert_all_seen(seen, "plants", WorldDef.Plants.size())
	_assert_all_seen(seen, "animals", WorldDef.Animals.size())
	_assert_all_seen(seen, "site", WorldDef.RingSite.SEABED)
	_assert_all_seen(seen, "anomaly", WorldDef.Anomaly.size())
	_assert_all_seen(seen, "minerals", WorldDef.Amount.size())
	_assert_all_seen(seen, "energy", WorldDef.Amount.size())
	assert_bool(seen.has("gas:true")).is_true()
	assert_bool(seen.has("type:%d" % WorldDef.LocationType.MOON)).is_true()
	assert_bool(seen.has("type:%d" % WorldDef.LocationType.RUINS)).is_true()


func _assert_all_seen(seen: Dictionary[String, bool], fact: String, count: int) -> void:
	for value: int in count:
		var key := "%s:%d" % [fact, value]
		assert_bool(seen.has(key)).override_failure_message(key).is_true()


## The temperature bands of act1-locations section 3 (-25/-70, 45/70) are reachable.
func test_extremes_reach_the_bands() -> void:
	var coldest: int = 0
	var hottest: int = 0
	for index: int in SAMPLE_SIZE:
		var facts := WorldFactRules.derive(StringName("world_%05d" % index), false)
		coldest = mini(coldest, facts.temperature_coldest_c)
		hottest = maxi(hottest, facts.temperature_hottest_c)
	assert_int(coldest).is_less_equal(-70)
	assert_int(hottest).is_greater_equal(70)


## The climate follows the air and the average temperature.
func test_climate_for() -> void:
	assert_int(WorldRecordFactRules.climate_for(B.FOREST, A.TOXIC, 20)).is_equal(C.TOXIC)
	assert_int(WorldRecordFactRules.climate_for(B.ICE, A.THIN, -10)).is_equal(C.FROZEN)
	assert_int(WorldRecordFactRules.climate_for(B.FOREST, A.BREATHABLE, 24)).is_equal(C.TROPICAL)
	assert_int(WorldRecordFactRules.climate_for(B.DESERT, A.THIN, 20)).is_equal(C.ARID)
	assert_int(WorldRecordFactRules.climate_for(B.STEPPE, A.BREATHABLE, 8)).is_equal(C.TEMPERATE)


## The checks catch inconsistent facts.
func test_consistency_errors_catch_mismatches() -> void:
	var facts := WorldFactRules.derive(&"world_check", false)
	facts.atmosphere = WorldDef.Atmosphere.BREATHABLE
	facts.life = WorldDef.Life.NONE
	facts.plants = WorldDef.Plants.NONE
	facts.animals = WorldDef.Animals.NONE
	facts.temperature_c = 30
	facts.temperature_coldest_c = 20
	facts.temperature_hottest_c = 40
	facts.climate = WorldDef.Climate.TROPICAL
	facts.terrain = WorldDef.Terrain.ICE
	facts.ring_site = WorldDef.RingSite.OPEN
	facts.swamp_gas = true
	var errors: Array[String] = WorldRecordFactRules.consistency_errors(facts)
	assert_array(errors).contains(["ice off a frozen world", "swamp gas off marsh"])


## Authored worlds copy every record fact from their WorldDef and are consistent.
func test_authored_worlds_set_record_facts() -> void:
	var def := WorldDef.new()
	def.id = &"world_test"
	def.temperature_c = -40
	def.temperature_coldest_c = -75
	def.temperature_hottest_c = -20
	def.location_type = WorldDef.LocationType.MOON
	def.climate = WorldDef.Climate.FROZEN
	def.terrain = WorldDef.Terrain.ICE
	def.weather = WorldDef.Weather.EXTREMES
	def.atmosphere = WorldDef.Atmosphere.THIN
	def.water = WorldDef.Water.SEA
	def.ring_site = WorldDef.RingSite.SEABED
	def.gravity_percent = 130
	def.day_length_hours = 40
	def.anomaly = WorldDef.Anomaly.STRONG
	def.minerals = WorldDef.Amount.HIGH
	def.rare_material = WorldDef.Amount.LOW
	def.energy_potential = WorldDef.Amount.MODERATE
	var facts := WorldFacts.from_def(def)
	assert_array(_record_summary(facts)).is_equal(
		[1, 0, 4, 2, 4, 0, 0, 6, false, 130, 40, 2, 3, 1, 2, -75, -20]
	)
	assert_array(WorldRecordFactRules.consistency_errors(facts)).is_empty()


## Every shipped authored world is consistent and passes its content checks.
func test_shipped_worlds_are_consistent() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var by_id: Dictionary[StringName, DefBase] = {}
	for other: WorldDef in defs.authored_worlds:
		by_id[other.id] = other
	for def: WorldDef in defs.authored_worlds:
		(
			assert_array(def.get_content_errors(by_id))
			. override_failure_message(String(def.id))
			. is_empty()
		)
		var facts := WorldFacts.from_def(def)
		var errors: Array[String] = WorldRecordFactRules.consistency_errors(facts)
		assert_array(errors).override_failure_message("%s: %s" % [def.id, errors]).is_empty()


## A def whose temperatures are out of order fails its content check.
func test_def_temperature_order_is_checked() -> void:
	var def := WorldDef.new()
	def.temperature_c = -30
	var defs: Dictionary[StringName, DefBase] = {}
	assert_array(def.get_content_errors(defs)).contains(
		["temperatures must run coldest <= average <= hottest"]
	)


## Every report fact has one saved name, and the saved names round-trip.
func test_report_knows_every_record_field() -> void:
	assert_int(WorldReport.FACT_NAMES.size()).is_equal(WorldReport.Fact.size())
	var report := WorldReport.new()
	for fact: int in WorldReport.Fact.size():
		report.raise(fact as WorldReport.Fact, WorldReport.Confidence.POOR, &"drone", fact)
	var data: Dictionary = JSON.parse_string(JSON.stringify(report.to_dict()))
	assert_array(WorldReport.validate_dict("w", data)).is_empty()
	assert_dict(WorldReport.from_dict(data).to_dict()).is_equal(report.to_dict())
	assert_int(WorldReport.CONFIDENCE_KEYS.size()).is_equal(WorldReport.Confidence.size())
