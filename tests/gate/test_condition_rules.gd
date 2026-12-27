## Tests for ConditionRules (M13-01): the bands of each condition from the facts at the
## thresholds of act1-locations section 3, Beyond for a Ring on the seabed or under a sealed
## dome (never procedural), the kit that covers each band, the band a loadout leaves, and the
## band a record shows once its fact is known.
## Bible: docs/content/act1-locations.md section 3 (conditions, kits)
extends GdUnitTestSuite

const C := KitDef.Condition
const B := KitDef.Band
const SITE := WorldDef.RingSite
const SAMPLE_SIZE: int = 2000


func _mild() -> WorldFacts:
	var facts := WorldFacts.new()
	facts.atmosphere = WorldDef.Atmosphere.BREATHABLE
	facts.temperature_c = 15
	facts.temperature_coldest_c = 0
	facts.temperature_hottest_c = 30
	facts.biohazard = WorldDef.Biohazard.NONE
	return facts


func test_a_mild_world_is_normal_everywhere() -> void:
	var facts := _mild()
	for each: KitDef.Band in ConditionRules.bands(facts):
		assert_int(each).is_equal(B.NORMAL)
	assert_int(ConditionRules.worst_band(facts)).is_equal(B.NORMAL)


func test_temperature_thresholds() -> void:
	var facts := _mild()
	for case: Array in [[-24, B.NORMAL], [-25, B.HARSH], [-69, B.HARSH], [-70, B.EXTREME]]:
		facts.temperature_coldest_c = case[0]
		assert_int(ConditionRules.band(facts, C.COLD)).is_equal(case[1])
	for case: Array in [[44, B.NORMAL], [45, B.HARSH], [69, B.HARSH], [70, B.EXTREME]]:
		facts.temperature_hottest_c = case[0]
		assert_int(ConditionRules.band(facts, C.HEAT)).is_equal(case[1])


func test_air_radiation_and_biohazard() -> void:
	var facts := _mild()
	var air: Array = [
		[WorldDef.Atmosphere.BREATHABLE, B.NORMAL],
		[WorldDef.Atmosphere.THIN, B.HARSH],
		[WorldDef.Atmosphere.TOXIC, B.EXTREME],
		[WorldDef.Atmosphere.NONE, B.EXTREME],
	]
	for case: Array in air:
		facts.atmosphere = case[0]
		assert_int(ConditionRules.band(facts, C.AIR)).is_equal(case[1])
	facts.atmosphere = WorldDef.Atmosphere.BREATHABLE
	facts.swamp_gas = true
	assert_int(ConditionRules.band(facts, C.AIR)).is_equal(B.HARSH)
	var radiation: Array = [
		[WorldDef.Radiation.NORMAL, B.NORMAL],
		[WorldDef.Radiation.RAISED, B.HARSH],
		[WorldDef.Radiation.HIGH, B.EXTREME],
	]
	for case: Array in radiation:
		facts.radiation = case[0]
		assert_int(ConditionRules.band(facts, C.RADIATION)).is_equal(case[1])
	facts.biohazard = WorldDef.Biohazard.LOW
	assert_int(ConditionRules.band(facts, C.BIOHAZARD)).is_equal(B.NORMAL)
	facts.biohazard = WorldDef.Biohazard.HIGH
	assert_int(ConditionRules.band(facts, C.BIOHAZARD)).is_equal(B.EXTREME)


## A ledge or canopy is Extreme terrain; the seabed and a sealed dome are Beyond; a Ring
## standing in water, half buried or in an ice cave is Normal.
func test_ring_sites() -> void:
	var facts := _mild()
	var cases: Array = [
		[SITE.OPEN, B.NORMAL],
		[SITE.LEDGE, B.EXTREME],
		[SITE.HALF_BURIED, B.NORMAL],
		[SITE.CANOPY, B.EXTREME],
		[SITE.ICE_CAVE, B.NORMAL],
		[SITE.IN_WATER, B.NORMAL],
		[SITE.SEABED, B.BEYOND],
		[SITE.SEALED_DOME, B.BEYOND],
	]
	for case: Array in cases:
		facts.ring_site = case[0]
		assert_int(ConditionRules.band(facts, C.TERRAIN)).is_equal(case[1])
	assert_int(ConditionRules.worst_band(facts)).is_equal(B.BEYOND)


func test_kit_for_each_band() -> void:
	assert_str(ConditionRules.kit_for(C.COLD, B.HARSH)).is_equal("kit_cold_weather_gear")
	assert_str(ConditionRules.kit_for(C.COLD, B.EXTREME)).is_equal("kit_arctic_habitat")
	assert_str(ConditionRules.kit_for(C.AIR, B.EXTREME)).is_equal("kit_sealed_suits")
	assert_str(ConditionRules.kit_for(C.BIOHAZARD, B.EXTREME)).is_equal("kit_sealed_suits")
	assert_str(ConditionRules.kit_for(C.TERRAIN, B.EXTREME)).is_equal("kit_climbing_rig")
	assert_str(ConditionRules.kit_for(C.TERRAIN, B.HARSH)).is_empty()
	assert_str(ConditionRules.kit_for(C.TERRAIN, B.BEYOND)).is_empty()
	assert_str(ConditionRules.kit_for(C.HEAT, B.NORMAL)).is_empty()


## A covering kit lowers the band by one; the wrong kit does nothing; the Extreme kit also
## covers Harsh; nothing lowers Beyond or Normal.
func test_effective_band_with_a_loadout() -> void:
	var facts := _mild()
	facts.temperature_coldest_c = -80
	var none: Array[StringName] = []
	var gear: Array[StringName] = [ConditionRules.COLD_WEATHER_GEAR]
	var habitat: Array[StringName] = [ConditionRules.ARCTIC_HABITAT]
	assert_int(ConditionRules.effective_band(facts, C.COLD, none)).is_equal(B.EXTREME)
	assert_int(ConditionRules.effective_band(facts, C.COLD, gear)).is_equal(B.EXTREME)
	assert_int(ConditionRules.effective_band(facts, C.COLD, habitat)).is_equal(B.HARSH)
	facts.temperature_coldest_c = -30
	assert_int(ConditionRules.effective_band(facts, C.COLD, gear)).is_equal(B.NORMAL)
	assert_int(ConditionRules.effective_band(facts, C.COLD, habitat)).is_equal(B.NORMAL)
	assert_int(ConditionRules.effective_band(facts, C.HEAT, gear)).is_equal(B.NORMAL)
	facts.ring_site = WorldDef.RingSite.SEABED
	var rig: Array[StringName] = [ConditionRules.CLIMBING_RIG]
	assert_int(ConditionRules.effective_band(facts, C.TERRAIN, rig)).is_equal(B.BEYOND)
	facts.ring_site = WorldDef.RingSite.CANOPY
	assert_int(ConditionRules.effective_band(facts, C.TERRAIN, rig)).is_equal(B.HARSH)
	facts.biohazard = WorldDef.Biohazard.HIGH
	var sealed: Array[StringName] = [ConditionRules.SEALED_SUITS]
	assert_int(ConditionRules.effective_band(facts, C.BIOHAZARD, sealed)).is_equal(B.HARSH)


## The band shows once the fact behind it is at least Estimated.
func test_shown_band_needs_the_fact() -> void:
	var facts := _mild()
	facts.temperature_coldest_c = -40
	var report := WorldReport.new()
	assert_int(ConditionRules.shown_band(facts, report, C.COLD)).is_equal(-1)
	assert_int(ConditionRules.shown_band(facts, null, C.COLD)).is_equal(-1)
	var entry := WorldReport.Entry.new()
	entry.confidence = WorldReport.Confidence.POOR
	report.entries[WorldReport.Fact.TEMPERATURE_EXTREMES] = entry
	assert_int(ConditionRules.shown_band(facts, report, C.COLD)).is_equal(B.HARSH)
	assert_int(ConditionRules.shown_band(facts, report, C.AIR)).is_equal(-1)


## Procedural worlds never stand on the seabed or under a dome, so nothing procedural is Beyond.
func test_no_procedural_world_is_beyond() -> void:
	for index: int in SAMPLE_SIZE:
		var facts := WorldFactRules.derive(StringName("world_%05d" % index), false)
		assert_int(ConditionRules.worst_band(facts)).is_less(B.BEYOND)


## The KitDefs load with the covers and bands ConditionRules gives them.
func test_kit_defs_match_the_rules() -> void:
	var dir: String = "res://data/kits/"
	var count: int = 0
	for file: String in DirAccess.get_files_at(dir):
		if not file.ends_with(".tres"):
			continue
		var kit: KitDef = load(dir + file)
		count += 1
		assert_array(kit.covers).is_not_empty()
		for condition: KitDef.Condition in kit.covers:
			assert_str(ConditionRules.kit_for(condition, kit.band)).is_equal(String(kit.id))
	assert_int(count).is_equal(9)
	var sealed: KitDef = load(dir + "kit_sealed_suits.tres")
	assert_array(sealed.covers).is_equal([C.AIR, C.BIOHAZARD])
	assert_str(sealed.needs_kit).is_equal("kit_rebreathers")


## A Harsh average (the Drone reads it) shows the cold or the heat before the extremes are known,
## with the true band; a mild average shows nothing (owner playtest 2026-12-27).
func test_a_harsh_average_shows_the_band() -> void:
	var facts := _mild()
	facts.temperature_c = -38
	facts.temperature_coldest_c = -75
	var report := WorldReport.new()
	var entry := WorldReport.Entry.new()
	entry.confidence = WorldReport.Confidence.POOR
	report.entries[WorldReport.Fact.TEMPERATURE] = entry
	assert_int(ConditionRules.shown_band(facts, report, C.COLD)).is_equal(B.EXTREME)
	assert_int(ConditionRules.shown_band(facts, report, C.HEAT)).is_equal(-1)
	facts.temperature_c = -10
	assert_int(ConditionRules.shown_band(facts, report, C.COLD)).is_equal(-1)
	facts.temperature_c = 50
	facts.temperature_hottest_c = 60
	assert_int(ConditionRules.shown_band(facts, report, C.HEAT)).is_equal(B.HARSH)
