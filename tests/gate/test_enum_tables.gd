## Every rule table indexed by an enum has one entry per value of that enum, so a value added to
## the enum (as M13-01 added WorldDef.RingSite.SEALED_DOME) cannot index out of range.
## Bible: technical-architecture.md#code-standards
extends GdUnitTestSuite


func _assert_size(table: Array, size: int, name: String) -> void:
	(
		assert_int(table.size())
		. override_failure_message("%s has %d entries, its enum %d" % [name, table.size(), size])
		. is_equal(size)
	)


func test_threat_tables() -> void:
	_assert_size(ThreatReasons._RING_ENVIRONMENTAL, WorldDef.RingSite.size(), "_RING_ENVIRONMENTAL")
	_assert_size(ThreatReasons._RING_OPERATIONAL, WorldDef.RingSite.size(), "_RING_OPERATIONAL")
	_assert_size(ThreatReasons._RING_KEYS, WorldDef.RingSite.size(), "_RING_KEYS")
	_assert_size(ThreatReasons._TERRAIN, WorldDef.Terrain.size(), "_TERRAIN")
	_assert_size(ThreatRules._WORLD_THREAT, ThreatRules.Level.size(), "_WORLD_THREAT")
	_assert_size(ThreatRules._CATEGORY_KEYS, ThreatRules.Category.size(), "_CATEGORY_KEYS")
	_assert_size(ThreatRules._LEVEL_KEYS, ThreatRules.Level.size(), "_LEVEL_KEYS")


func test_world_fact_tables() -> void:
	var biomes: int = WorldDef.Biome.size()
	var airs: int = WorldDef.Atmosphere.size()
	_assert_size(WorldRecordFactRules._TERRAIN_BY_BIOME, biomes, "_TERRAIN_BY_BIOME")
	_assert_size(WorldRecordFactRules._WATER_BY_BIOME, biomes, "_WATER_BY_BIOME")
	_assert_size(WorldRecordFactRules._SWING_BY_AIR, airs, "_SWING_BY_AIR")
	_assert_size(WorldRecordFactRules._WEATHER_WEIGHTS, WorldDef.Weather.size(), "_WEATHER_WEIGHTS")
	_assert_size(WorldRecordFactRules._ANIMAL_WEIGHTS, WorldDef.Animals.size(), "_ANIMAL_WEIGHTS")
	_assert_size(WorldRecordFactRules._ANOMALY_WEIGHTS, WorldDef.Anomaly.size(), "_ANOMALY_WEIGHTS")
	for table: Array in [
		WorldRecordFactRules._MINERAL_WEIGHTS,
		WorldRecordFactRules._RARE_WEIGHTS,
		WorldRecordFactRules._ENERGY_WEIGHTS,
	]:
		_assert_size(table, WorldDef.Amount.size(), "an Amount weight table")
	_assert_size(WorldFactRules._SKY_BY_AIR, airs, "_SKY_BY_AIR")
	_assert_size(WorldFactRules._AIR_BY_BIOME, biomes, "_AIR_BY_BIOME")
	_assert_size(WorldFactRules._LIFE_BY_BIOME, biomes, "_LIFE_BY_BIOME")
	_assert_size(WorldFactRules._BASE_TEMPERATURE_C, biomes, "_BASE_TEMPERATURE_C")
	_assert_size(WorldFactRules._HAZARD_BY_LIFE, WorldDef.Life.size(), "_HAZARD_BY_LIFE")
	_assert_size(
		WorldFactRules._TARGETS_BY_STRUCTURES, WorldDef.Structures.size(), "_TARGETS_BY_STRUCTURES"
	)


## A Ring under a sealed dome (CROWN) is beyond any team, not a fall: Operational High, no
## Environmental reason; the photo shows the Ring site.
func test_sealed_dome() -> void:
	var facts := WorldFacts.new()
	facts.atmosphere = WorldDef.Atmosphere.BREATHABLE
	facts.temperature_c = 15
	facts.temperature_hottest_c = 15
	facts.water = WorldDef.Water.RIVERS
	facts.ring_site = WorldDef.RingSite.SEALED_DOME
	var operational: ThreatRules.Assessment = ThreatRules.assess(
		facts, ThreatRules.Category.OPERATIONAL
	)
	assert_int(operational.level).is_equal(ThreatRules.Level.HIGH)
	assert_array(operational.reasons).contains([&"THREAT_REASON_RING_SEALED_DOME"])
	assert_int(ThreatRules.level_of(facts, ThreatRules.Category.ENVIRONMENTAL)).is_equal(
		ThreatRules.Level.NONE
	)
	assert_array(PhotoCues.cues_of(facts)).contains([PhotoCues.Cue.RING_SITE])
