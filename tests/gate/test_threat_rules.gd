## Tests for ThreatRules and ThreatReasons.findings (M11-03): each category's level and reasons
## from the facts, Inhabitants hidden until people are found, Operational with no check, the
## single threat as the highest check category (the authored worlds' levels), determinism, and
## every reason translated.
## Bible: docs/content/location-record.md section 3, docs/content/act1-locations.md section 4
extends GdUnitTestSuite

const C := ThreatRules.Category
const L := ThreatRules.Level
const SEED: int = 20_261_201


## A calm world: temperate, breathable, flat, lifeless, no water, nothing built. Every check
## category is NONE.
func _calm() -> WorldFacts:
	var facts := WorldFacts.new()
	facts.world_id = &"calm"
	facts.atmosphere = WorldDef.Atmosphere.BREATHABLE
	facts.sky = WorldDef.SkyColour.BLUE
	facts.temperature_c = 15
	facts.temperature_coldest_c = 5
	facts.temperature_hottest_c = 25
	facts.biohazard = WorldDef.Biohazard.NONE
	facts.structures = WorldDef.Structures.NONE
	facts.water = WorldDef.Water.RIVERS
	return facts


func _assert_level(facts: WorldFacts, category: C, level: L, reason: StringName) -> void:
	var assessment: ThreatRules.Assessment = ThreatRules.assess(facts, category)
	assert_int(assessment.level).override_failure_message(str(assessment.reasons)).is_equal(level)
	if not reason.is_empty():
		assert_array(assessment.reasons).contains([reason])


func test_calm_world_is_none_everywhere() -> void:
	var facts := _calm()
	for category: C in ThreatRules.CHECK_CATEGORIES:
		assert_int(ThreatRules.level_of(facts, category)).is_equal(L.NONE)
		assert_array(ThreatRules.assess(facts, category).reasons).is_empty()
	assert_int(ThreatRules.highest_level(facts)).is_equal(L.NONE)
	assert_int(ThreatRules.world_threat(facts)).is_equal(WorldDef.Threat.LOW)


## Cold and heat by the average (Extreme High; Moderate from -38 °C or 45 °C); a Harsh coldest
## alone is Low, and so is Moderate cold or heat on an airless world (the team is in suits).
func test_environmental_temperature() -> void:
	var facts := _calm()
	facts.temperature_c = -38
	facts.temperature_coldest_c = -50
	_assert_level(facts, C.ENVIRONMENTAL, L.MODERATE, &"THREAT_REASON_HARSH_COLD")
	facts.temperature_c = -20
	facts.temperature_coldest_c = -32
	_assert_level(facts, C.ENVIRONMENTAL, L.LOW, &"THREAT_REASON_COLD")
	facts.temperature_c = -37
	_assert_level(facts, C.ENVIRONMENTAL, L.LOW, &"THREAT_REASON_COLD")
	facts.temperature_c = -45
	facts.atmosphere = WorldDef.Atmosphere.NONE
	_assert_level(facts, C.ENVIRONMENTAL, L.LOW, &"THREAT_REASON_COLD")
	facts.temperature_c = -70
	facts.temperature_coldest_c = -80
	_assert_level(facts, C.ENVIRONMENTAL, L.HIGH, &"THREAT_REASON_EXTREME_COLD")
	facts = _calm()
	facts.temperature_c = 50
	facts.temperature_hottest_c = 60
	_assert_level(facts, C.ENVIRONMENTAL, L.MODERATE, &"THREAT_REASON_HARSH_HEAT")
	facts.temperature_c = 72
	facts.temperature_hottest_c = 80
	_assert_level(facts, C.ENVIRONMENTAL, L.HIGH, &"THREAT_REASON_EXTREME_HEAT")
	facts.temperature_c = 30
	facts.temperature_hottest_c = 46
	_assert_level(facts, C.ENVIRONMENTAL, L.LOW, &"THREAT_REASON_HEAT")


## Air, radiation, terrain, a ledge, weather and gravity.
func test_environmental_other_reasons() -> void:
	var cases: Array = [
		[&"atmosphere", WorldDef.Atmosphere.THIN, L.LOW, &"THREAT_REASON_THIN_AIR"],
		[&"atmosphere", WorldDef.Atmosphere.NONE, L.LOW, &"THREAT_REASON_NO_AIR"],
		[&"atmosphere", WorldDef.Atmosphere.TOXIC, L.MODERATE, &"THREAT_REASON_TOXIC_AIR"],
		[&"radiation", WorldDef.Radiation.RAISED, L.LOW, &"THREAT_REASON_RADIATION"],
		[&"radiation", WorldDef.Radiation.HIGH, L.HIGH, &"THREAT_REASON_HIGH_RADIATION"],
		[&"terrain", WorldDef.Terrain.BROKEN, L.LOW, &"THREAT_REASON_BROKEN_GROUND"],
		[&"terrain", WorldDef.Terrain.MOUNTAINOUS, L.MODERATE, &"THREAT_REASON_MOUNTAINS"],
		[&"terrain", WorldDef.Terrain.ICE, L.LOW, &"THREAT_REASON_ICE"],
		[&"ring_site", WorldDef.RingSite.LEDGE, L.HIGH, &"THREAT_REASON_RING_LEDGE"],
		[&"ring_site", WorldDef.RingSite.CANOPY, L.MODERATE, &"THREAT_REASON_RING_CANOPY"],
		[&"weather", WorldDef.Weather.STORMS, L.LOW, &"THREAT_REASON_STORMS"],
		[&"weather", WorldDef.Weather.EXTREMES, L.MODERATE, &"THREAT_REASON_EXTREME_WEATHER"],
		[&"gravity_percent", 130, L.LOW, &"THREAT_REASON_GRAVITY"],
		[&"gravity_percent", 45, L.MODERATE, &"THREAT_REASON_GRAVITY"],
	]
	for entry: Array in cases:
		var facts := _calm()
		var property: StringName = entry[0]
		var level: L = entry[2]
		var reason: StringName = entry[3]
		facts.set(property, entry[1])
		_assert_level(facts, C.ENVIRONMENTAL, level, reason)
	var flat_ice := _calm()
	flat_ice.ring_site = WorldDef.RingSite.ICE_CAVE
	_assert_level(flat_ice, C.ENVIRONMENTAL, L.NONE, &"")


## Swamp gas in a green haze is High (MIRE); spores where dense growth meets a biohazard.
func test_biological() -> void:
	var mire := _calm()
	mire.terrain = WorldDef.Terrain.MARSH
	mire.water = WorldDef.Water.STANDING
	mire.swamp_gas = true
	_assert_level(mire, C.BIOLOGICAL, L.MODERATE, &"THREAT_REASON_SWAMP_GAS")
	mire.sky = WorldDef.SkyColour.GREEN
	_assert_level(mire, C.BIOLOGICAL, L.HIGH, &"THREAT_REASON_SWAMP_GAS")
	assert_array(ThreatRules.assess(mire, C.BIOLOGICAL).reasons).contains(
		[&"THREAT_REASON_STANDING_WATER"]
	)
	var orchard := _calm()
	orchard.plants = WorldDef.Plants.DENSE
	_assert_level(orchard, C.BIOLOGICAL, L.LOW, &"THREAT_REASON_DENSE_PLANTS")
	orchard.biohazard = WorldDef.Biohazard.LOW
	_assert_level(orchard, C.BIOLOGICAL, L.LOW, &"THREAT_REASON_DENSE_PLANTS")
	orchard.climate = WorldDef.Climate.TROPICAL
	_assert_level(orchard, C.BIOLOGICAL, L.MODERATE, &"THREAT_REASON_SPORES")
	var hazard := _calm()
	hazard.biohazard = WorldDef.Biohazard.HIGH
	_assert_level(hazard, C.BIOLOGICAL, L.MODERATE, &"THREAT_REASON_SEVERE_BIOHAZARD")
	hazard.plants = WorldDef.Plants.DENSE
	hazard.water = WorldDef.Water.STANDING
	_assert_level(hazard, C.BIOLOGICAL, L.HIGH, &"THREAT_REASON_SEVERE_BIOHAZARD")
	var haze := _calm()
	haze.sky = WorldDef.SkyColour.OCHRE
	_assert_level(haze, C.BIOLOGICAL, L.LOW, &"THREAT_REASON_HAZE")


## Guards make Hostile High; large animals Moderate; signs or animals Low.
func test_hostile() -> void:
	var facts := _calm()
	facts.animals = WorldDef.Animals.SIGNS
	_assert_level(facts, C.HOSTILE, L.LOW, &"THREAT_REASON_ANIMAL_SIGNS")
	facts.animals = WorldDef.Animals.PRESENT
	_assert_level(facts, C.HOSTILE, L.LOW, &"THREAT_REASON_ANIMALS_PRESENT")
	facts.animals = WorldDef.Animals.LARGE
	_assert_level(facts, C.HOSTILE, L.MODERATE, &"THREAT_REASON_ANIMALS")
	facts.is_guarded = true
	_assert_level(facts, C.HOSTILE, L.HIGH, &"THREAT_REASON_GUARDED")
	assert_int(ThreatRules.world_threat(facts)).is_equal(WorldDef.Threat.HIGH)


## Stonework Low; a ruined complex Moderate (BELLWORKS); power still in the works raises it.
func test_technological() -> void:
	var facts := _calm()
	facts.structures = WorldDef.Structures.WORKED_STONE
	_assert_level(facts, C.TECHNOLOGICAL, L.LOW, &"THREAT_REASON_STONEWORK")
	facts.structures = WorldDef.Structures.RUINS
	facts.location_type = WorldDef.LocationType.RUINS
	_assert_level(facts, C.TECHNOLOGICAL, L.MODERATE, &"THREAT_REASON_RUIN_COMPLEX")
	facts.energy_potential = WorldDef.Amount.HIGH
	_assert_level(facts, C.TECHNOLOGICAL, L.HIGH, &"THREAT_REASON_LIVE_MECHANISM")
	facts.energy_potential = WorldDef.Amount.MODERATE
	facts.location_type = WorldDef.LocationType.PLANET
	_assert_level(facts, C.TECHNOLOGICAL, L.LOW, &"THREAT_REASON_LIVE_MECHANISM")
	var bare := _calm()
	bare.energy_potential = WorldDef.Amount.HIGH
	_assert_level(bare, C.TECHNOLOGICAL, L.NONE, &"")


## A faint anomaly Low, a strong one Moderate, High beside high radiation.
func test_anomalous() -> void:
	var facts := _calm()
	facts.anomaly = WorldDef.Anomaly.FAINT
	_assert_level(facts, C.ANOMALOUS, L.LOW, &"THREAT_REASON_ANOMALY_FAINT")
	facts.anomaly = WorldDef.Anomaly.STRONG
	_assert_level(facts, C.ANOMALOUS, L.MODERATE, &"THREAT_REASON_ANOMALY_STRONG")
	facts.radiation = WorldDef.Radiation.HIGH
	_assert_level(facts, C.ANOMALOUS, L.HIGH, &"THREAT_REASON_ANOMALY_STRONG")


## Inhabitants is real (it counts in the highest) but listed only once people are found.
func test_inhabitants_hidden_until_people_found() -> void:
	var facts := _calm()
	facts.life = WorldDef.Life.PEOPLE
	_assert_level(facts, C.INHABITANTS, L.LOW, &"THREAT_REASON_PEOPLE")
	assert_array(ThreatRules.visible_categories(false)).is_equal(
		[C.ENVIRONMENTAL, C.BIOLOGICAL, C.HOSTILE, C.TECHNOLOGICAL, C.ANOMALOUS]
	)
	assert_array(ThreatRules.visible_categories(true)).is_equal(ThreatRules.CHECK_CATEGORIES)
	var hidden: Array[C] = []
	for assessment: ThreatRules.Assessment in ThreatRules.panel(facts, false):
		hidden.append(assessment.category)
	assert_array(hidden).not_contains([C.INHABITANTS])
	assert_int(ThreatRules.panel(facts, true).size()).is_equal(6)
	assert_int(ThreatRules.highest_level(facts)).is_equal(L.LOW)


## Operational: the Ring site, water, gravity and day length, with notes; never in the highest.
func test_operational() -> void:
	var facts := _calm()
	var notes: ThreatRules.Assessment = ThreatRules.assess(facts, C.OPERATIONAL)
	assert_int(notes.level).is_equal(L.NONE)
	assert_array(notes.reasons).contains_exactly([&"THREAT_REASON_WATER_SUPPLY"])
	facts.water = WorldDef.Water.SEA
	facts.ring_site = WorldDef.RingSite.SEABED
	facts.day_length_hours = 50
	facts.gravity_percent = 70
	notes = ThreatRules.assess(facts, C.OPERATIONAL)
	assert_int(notes.level).is_equal(L.HIGH)
	(
		assert_array(notes.reasons)
		. contains_exactly(
			[
				&"THREAT_REASON_RING_SEABED",
				&"THREAT_REASON_WATER_SUPPLY",
				&"THREAT_REASON_GRAVITY",
				&"THREAT_REASON_LONG_DAY",
			]
		)
	)
	assert_int(ThreatRules.highest_level(facts)).is_equal(L.LOW)
	facts.water = WorldDef.Water.NONE
	facts.ring_site = WorldDef.RingSite.HALF_BURIED
	facts.day_length_hours = 12
	notes = ThreatRules.assess(facts, C.OPERATIONAL)
	assert_array(notes.reasons).contains([&"THREAT_REASON_NO_WATER", &"THREAT_REASON_SHORT_DAY"])


## The single threat maps None and Low to LOW, Moderate to MED, High to HIGH.
func test_world_threat_mapping() -> void:
	assert_int(ThreatRules.to_world_threat(L.NONE)).is_equal(WorldDef.Threat.LOW)
	assert_int(ThreatRules.to_world_threat(L.LOW)).is_equal(WorldDef.Threat.LOW)
	assert_int(ThreatRules.to_world_threat(L.MODERATE)).is_equal(WorldDef.Threat.MED)
	assert_int(ThreatRules.to_world_threat(L.HIGH)).is_equal(WorldDef.Threat.HIGH)


## Every world of the real galaxy carries the highest category as its threat; the authored
## worlds' levels (STILLWATER changed to MED: large animals, as act1-locations.md lists).
func test_authored_and_galaxy_threats() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var galaxy := GameSetup.build_galaxy(RandomState.derive_seed(SEED, &"galaxy"), defs)
	for record: WorldRecord in galaxy.all_worlds():
		var facts: WorldFacts = WorldFactRules.facts_of(record)
		assert_int(facts.threat).is_equal(ThreatRules.world_threat(facts))
	var expected: Dictionary[StringName, WorldDef.Threat] = {
		&"world_sill": WorldDef.Threat.LOW,
		&"world_lintel": WorldDef.Threat.LOW,
		&"world_milestone": WorldDef.Threat.MED,
		&"world_stillwater": WorldDef.Threat.MED,
		&"world_hearth": WorldDef.Threat.LOW,
		# MED from mountainous terrain until M13-04 re-authors TOLLGATE with its guards (Hostile
		# High, act1-locations.md section 4); PO ruling on #664.
		&"world_tollgate": WorldDef.Threat.MED,
	}
	for id: StringName in expected:
		var facts: WorldFacts = WorldFactRules.facts_for_id(galaxy, id)
		assert_int(facts.threat).override_failure_message(String(id)).is_equal(expected[id])
	var milestone: WorldFacts = WorldFactRules.facts_for_id(galaxy, &"world_milestone")
	_assert_level(milestone, C.ENVIRONMENTAL, L.MODERATE, &"THREAT_REASON_HARSH_COLD")
	var stillwater: WorldFacts = WorldFactRules.facts_for_id(galaxy, &"world_stillwater")
	_assert_level(stillwater, C.HOSTILE, L.MODERATE, &"THREAT_REASON_ANIMALS")
	var lintel: WorldFacts = WorldFactRules.facts_for_id(galaxy, &"world_lintel")
	_assert_level(lintel, C.ANOMALOUS, L.LOW, &"THREAT_REASON_ANOMALY_FAINT")
	_assert_level(lintel, C.ENVIRONMENTAL, L.LOW, &"THREAT_REASON_THIN_AIR")


## Unguarded procedural worlds land near LOW 45-55%, MED 35-45%, HIGH 5-12% (PO ruling on #664).
func test_procedural_spread() -> void:
	var counts: Array[int] = [0, 0, 0, 0]
	var sample: int = 5000
	for index: int in sample:
		counts[WorldFactRules.derive(StringName("world_%05d" % index), false).threat] += 1
	var message: String = str(counts)
	assert_int(counts[WorldDef.Threat.UNKNOWN]).is_zero()
	(
		assert_float(100.0 * counts[WorldDef.Threat.LOW] / sample)
		. override_failure_message(message)
		. is_between(44.0, 56.0)
	)
	(
		assert_float(100.0 * counts[WorldDef.Threat.MED] / sample)
		. override_failure_message(message)
		. is_between(34.0, 46.0)
	)
	(
		assert_float(100.0 * counts[WorldDef.Threat.HIGH] / sample)
		. override_failure_message(message)
		. is_between(5.0, 12.0)
	)


## The same facts always give the same assessments.
func test_deterministic() -> void:
	for index: int in 100:
		var id := StringName("world_%04d" % index)
		var first := WorldFactRules.derive(id, false)
		var second := WorldFactRules.derive(id, false)
		for category: C in C.values():
			var one: ThreatRules.Assessment = ThreatRules.assess(first, category)
			var two: ThreatRules.Assessment = ThreatRules.assess(second, category)
			assert_int(two.level).is_equal(one.level)
			assert_array(two.reasons).is_equal(one.reasons)


## Every reason key ThreatReasons names, and every category and level key, has its English
## and Brazilian Portuguese text.
func test_every_key_translated() -> void:
	var keys: Dictionary[StringName, bool] = {}
	var source: String = FileAccess.get_file_as_string("res://src/gate/threat_reasons.gd")
	var pattern := RegEx.create_from_string('&"(THREAT_REASON_[A-Z_]+)"')
	for found: RegExMatch in pattern.search_all(source):
		keys[StringName(found.get_string(1))] = true
	assert_int(keys.size()).is_greater(40)
	for category: C in C.values():
		keys[ThreatRules.category_key(category)] = true
	for level: L in L.values():
		keys[ThreatRules.level_key(level)] = true
	var was: String = TranslationServer.get_locale()
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for key: StringName in keys:
			var text: String = String(TranslationServer.translate(key))
			assert_str(text).override_failure_message("%s %s" % [locale, key]).is_not_equal(key)
	TranslationServer.set_locale(was)
