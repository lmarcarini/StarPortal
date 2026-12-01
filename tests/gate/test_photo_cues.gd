## Tests for PhotoCues (M11-03): the cue table row by row (which facts show which cue and the
## range each gives), lowering cues, guards as a certain High, Unknown where nothing shows, the
## worked ice-world example, estimates from the cues alone, and determinism.
## Bible: docs/content/location-record.md section 4 (Step 2) and section 8
extends GdUnitTestSuite

const Q := PhotoCues.Cue
const C := ThreatRules.Category
const L := ThreatRules.Level
## Reasons no picture shows: the measured temperature (and the Harsh extremes), the air's makeup,
## radiation, biohazard and the spores it makes, gravity, power left in old works, and a strong
## anomaly's strength. Only these may put a true level above an estimate's top.
const HIDDEN_REASONS: Array[StringName] = [
	&"THREAT_REASON_EXTREME_COLD",
	&"THREAT_REASON_HARSH_COLD",
	&"THREAT_REASON_COLD",
	&"THREAT_REASON_EXTREME_HEAT",
	&"THREAT_REASON_HARSH_HEAT",
	&"THREAT_REASON_HEAT",
	&"THREAT_REASON_THIN_AIR",
	&"THREAT_REASON_NO_AIR",
	&"THREAT_REASON_TOXIC_AIR",
	&"THREAT_REASON_RADIATION",
	&"THREAT_REASON_HIGH_RADIATION",
	&"THREAT_REASON_BIOHAZARD",
	&"THREAT_REASON_SEVERE_BIOHAZARD",
	&"THREAT_REASON_SPORES",
	&"THREAT_REASON_GRAVITY",
	&"THREAT_REASON_LIVE_MECHANISM",
	&"THREAT_REASON_ANOMALY_STRONG",
	&"THREAT_REASON_SHORT_DAY",
	&"THREAT_REASON_LONG_DAY",
	&"THREAT_REASON_NO_WATER",
]


## A temperate marsh (no cue of its own) with sparse plants and no water: shows no cue at all.
func _plain() -> WorldFacts:
	var facts := WorldFacts.new()
	facts.atmosphere = WorldDef.Atmosphere.BREATHABLE
	facts.sky = WorldDef.SkyColour.BLUE
	facts.climate = WorldDef.Climate.TEMPERATE
	facts.terrain = WorldDef.Terrain.MARSH
	facts.plants = WorldDef.Plants.SPARSE
	facts.structures = WorldDef.Structures.NONE
	return facts


func _assert_range(cues: Array[Q], category: C, low: L, high: L) -> void:
	var estimate: PhotoCues.Estimate = PhotoCues.estimate(cues, category)
	var message: String = "%s %s: %s..%s" % [cues, category, estimate.low, estimate.high]
	assert_bool(estimate.is_known).override_failure_message(message).is_true()
	assert_int(estimate.low).override_failure_message(message).is_equal(low)
	assert_int(estimate.high).override_failure_message(message).is_equal(high)


func test_plain_world_shows_nothing() -> void:
	var cues: Array[Q] = PhotoCues.cues_of(_plain())
	assert_array(cues).is_empty()
	for estimate: PhotoCues.Estimate in PhotoCues.estimates(cues, true):
		assert_bool(estimate.is_known).is_false()
		assert_array(estimate.cues).is_empty()


## Each row of the cue table: the fact value that makes the photo show the cue, and one beside
## it that does not.
func test_cue_table_facts() -> void:
	var rows: Array = [
		[Q.SNOW_ICE, &"climate", WorldDef.Climate.FROZEN, WorldDef.Climate.TEMPERATE],
		[Q.SNOW_ICE, &"terrain", WorldDef.Terrain.ICE, WorldDef.Terrain.FLAT],
		[Q.SNOW_ICE, &"ring_site", WorldDef.RingSite.ICE_CAVE, WorldDef.RingSite.OPEN],
		[Q.HEAT, &"terrain", WorldDef.Terrain.DUNES, WorldDef.Terrain.ICE],
		[Q.HEAT, &"temperature_c", 35, 34],
		[Q.CRACKED_EARTH, &"climate", WorldDef.Climate.ARID, WorldDef.Climate.TEMPERATE],
		[Q.ROUGH_GROUND, &"terrain", WorldDef.Terrain.BROKEN, WorldDef.Terrain.FLAT],
		[Q.ROUGH_GROUND, &"terrain", WorldDef.Terrain.MOUNTAINOUS, WorldDef.Terrain.MARSH],
		[Q.FLAT_GROUND, &"terrain", WorldDef.Terrain.FLAT, WorldDef.Terrain.BROKEN],
		[Q.STORM, &"weather", WorldDef.Weather.STORMS, WorldDef.Weather.CALM],
		[Q.STORM, &"weather", WorldDef.Weather.EXTREMES, WorldDef.Weather.CALM],
		[Q.HAZE, &"sky", WorldDef.SkyColour.GREEN, WorldDef.SkyColour.BLUE],
		[Q.HAZE, &"sky", WorldDef.SkyColour.OCHRE, WorldDef.SkyColour.OVERCAST],
		[Q.HAZE, &"atmosphere", WorldDef.Atmosphere.TOXIC, WorldDef.Atmosphere.THIN],
		[Q.HAZE, &"swamp_gas", true, false],
		[Q.DENSE_PLANTS, &"plants", WorldDef.Plants.DENSE, WorldDef.Plants.SPARSE],
		[Q.BARE_GROUND, &"plants", WorldDef.Plants.NONE, WorldDef.Plants.SPARSE],
		[Q.ANIMALS, &"animals", WorldDef.Animals.SIGNS, WorldDef.Animals.NONE],
		[Q.ANIMALS, &"animals", WorldDef.Animals.LARGE, WorldDef.Animals.NONE],
		[Q.WATER, &"water", WorldDef.Water.STANDING, WorldDef.Water.NONE],
		[Q.WATER, &"water", WorldDef.Water.RIVERS, WorldDef.Water.NONE],
		[Q.RUINS, &"structures", WorldDef.Structures.RUINS, WorldDef.Structures.NONE],
		[Q.RUINS, &"structures", WorldDef.Structures.WORKED_STONE, WorldDef.Structures.SETTLEMENT],
		[Q.RUINS, &"location_type", WorldDef.LocationType.RUINS, WorldDef.LocationType.OUTPOST],
		[Q.ODD_LIGHTS, &"anomaly", WorldDef.Anomaly.FAINT, WorldDef.Anomaly.NONE],
		[Q.ODD_LIGHTS, &"anomaly", WorldDef.Anomaly.STRONG, WorldDef.Anomaly.NONE],
		[Q.RING_SITE, &"ring_site", WorldDef.RingSite.LEDGE, WorldDef.RingSite.OPEN],
		[Q.RING_SITE, &"ring_site", WorldDef.RingSite.HALF_BURIED, WorldDef.RingSite.OPEN],
		[Q.RING_SITE, &"ring_site", WorldDef.RingSite.CANOPY, WorldDef.RingSite.OPEN],
		[Q.RING_SITE, &"ring_site", WorldDef.RingSite.IN_WATER, WorldDef.RingSite.OPEN],
		[Q.RING_SITE, &"ring_site", WorldDef.RingSite.SEABED, WorldDef.RingSite.OPEN],
		[Q.GUARDS, &"is_guarded", true, false],
		[
			Q.GIANT_PLANET,
			&"location_type",
			WorldDef.LocationType.MOON,
			WorldDef.LocationType.PLANET
		],
	]
	for row: Array in rows:
		var cue: Q = row[0]
		var property: StringName = row[1]
		var shown := _plain()
		shown.set(property, row[2])
		assert_array(PhotoCues.cues_of(shown)).override_failure_message(str(row)).contains([cue])
		var hidden := _plain()
		hidden.set(property, row[3])
		assert_array(PhotoCues.cues_of(hidden)).override_failure_message(str(row)).not_contains(
			[cue]
		)
	var hot_arid := _plain()
	hot_arid.climate = WorldDef.Climate.ARID
	hot_arid.temperature_c = 40
	assert_array(PhotoCues.cues_of(hot_arid)).is_equal([Q.HEAT])


## Each raising cue alone: the categories it raises and their ranges.
func test_cue_table_ranges() -> void:
	_assert_range([Q.SNOW_ICE], C.ENVIRONMENTAL, L.LOW, L.HIGH)
	_assert_range([Q.HEAT], C.ENVIRONMENTAL, L.LOW, L.HIGH)
	_assert_range([Q.CRACKED_EARTH], C.ENVIRONMENTAL, L.NONE, L.MODERATE)
	_assert_range([Q.ROUGH_GROUND], C.ENVIRONMENTAL, L.LOW, L.HIGH)
	_assert_range([Q.FLAT_GROUND], C.ENVIRONMENTAL, L.NONE, L.LOW)
	_assert_range([Q.STORM], C.ENVIRONMENTAL, L.LOW, L.MODERATE)
	_assert_range([Q.HAZE], C.ENVIRONMENTAL, L.NONE, L.MODERATE)
	_assert_range([Q.HAZE], C.BIOLOGICAL, L.LOW, L.HIGH)
	_assert_range([Q.DENSE_PLANTS], C.BIOLOGICAL, L.LOW, L.MODERATE)
	_assert_range([Q.DENSE_PLANTS], C.HOSTILE, L.NONE, L.LOW)
	_assert_range([Q.BARE_GROUND], C.BIOLOGICAL, L.NONE, L.LOW)
	_assert_range([Q.BARE_GROUND], C.HOSTILE, L.NONE, L.LOW)
	_assert_range([Q.ANIMALS], C.HOSTILE, L.LOW, L.MODERATE)
	_assert_range([Q.WATER], C.BIOLOGICAL, L.NONE, L.LOW)
	_assert_range([Q.WATER], C.OPERATIONAL, L.NONE, L.LOW)
	_assert_range([Q.RUINS], C.TECHNOLOGICAL, L.LOW, L.MODERATE)
	_assert_range([Q.ODD_LIGHTS], C.ANOMALOUS, L.LOW, L.HIGH)
	_assert_range([Q.RING_SITE], C.OPERATIONAL, L.LOW, L.HIGH)
	_assert_range([Q.RING_SITE], C.ENVIRONMENTAL, L.NONE, L.HIGH)
	for category: C in C.values():
		assert_bool(PhotoCues.estimate([Q.GIANT_PLANET], category).is_known).is_false()


## Flat ground brings the top of snow and heat down one step; nothing else is countered, so a
## lowering cue never takes the top below what a visible cue's own facts can set (storms on a
## plain, tracks on bare rock, standing water among bare rock, a Ring in the sea).
func test_lowering_cues() -> void:
	_assert_range([Q.SNOW_ICE, Q.FLAT_GROUND], C.ENVIRONMENTAL, L.LOW, L.MODERATE)
	_assert_range([Q.HEAT, Q.FLAT_GROUND], C.ENVIRONMENTAL, L.LOW, L.MODERATE)
	_assert_range([Q.CRACKED_EARTH, Q.FLAT_GROUND], C.ENVIRONMENTAL, L.NONE, L.LOW)
	_assert_range([Q.FLAT_GROUND, Q.STORM], C.ENVIRONMENTAL, L.LOW, L.MODERATE)
	_assert_range([Q.SNOW_ICE, Q.FLAT_GROUND, Q.STORM], C.ENVIRONMENTAL, L.LOW, L.MODERATE)
	_assert_range([Q.ANIMALS, Q.BARE_GROUND], C.HOSTILE, L.LOW, L.MODERATE)
	_assert_range([Q.BARE_GROUND, Q.WATER], C.BIOLOGICAL, L.NONE, L.LOW)
	_assert_range([Q.RING_SITE, Q.WATER], C.OPERATIONAL, L.LOW, L.HIGH)
	_assert_range([Q.STORM, Q.SNOW_ICE], C.ENVIRONMENTAL, L.LOW, L.HIGH)


## Guards at the Ring: Hostile High for certain, whatever else shows.
func test_guards_are_certain_high() -> void:
	var cues: Array[Q] = [Q.BARE_GROUND, Q.GUARDS]
	var hostile: PhotoCues.Estimate = PhotoCues.estimate(cues, C.HOSTILE)
	assert_bool(hostile.is_certain).is_true()
	assert_int(hostile.low).is_equal(L.HIGH)
	assert_int(hostile.high).is_equal(L.HIGH)
	assert_array(hostile.cues).is_equal([Q.BARE_GROUND, Q.GUARDS])
	assert_bool(PhotoCues.estimate(cues, C.BIOLOGICAL).is_certain).is_false()


## Section 8's ice world: frozen flat plain, no plants, no tracks, the Ring on open ground and a
## broken wall. Environmental Low–Moderate, Biological and Hostile None–Low, Technological from
## the ruins, Anomalous and Operational Unknown; the true Environmental (Moderate) is in range.
func test_worked_ice_world() -> void:
	var facts := _plain()
	facts.climate = WorldDef.Climate.FROZEN
	facts.terrain = WorldDef.Terrain.FLAT
	facts.plants = WorldDef.Plants.NONE
	facts.structures = WorldDef.Structures.RUINS
	facts.atmosphere = WorldDef.Atmosphere.THIN
	facts.temperature_c = -38
	facts.temperature_coldest_c = -45
	var cues: Array[Q] = PhotoCues.cues_of(facts)
	assert_array(cues).is_equal([Q.SNOW_ICE, Q.FLAT_GROUND, Q.BARE_GROUND, Q.RUINS])
	_assert_range(cues, C.ENVIRONMENTAL, L.LOW, L.MODERATE)
	_assert_range(cues, C.BIOLOGICAL, L.NONE, L.LOW)
	_assert_range(cues, C.HOSTILE, L.NONE, L.LOW)
	_assert_range(cues, C.TECHNOLOGICAL, L.LOW, L.MODERATE)
	assert_bool(PhotoCues.estimate(cues, C.ANOMALOUS).is_known).is_false()
	assert_bool(PhotoCues.estimate(cues, C.OPERATIONAL).is_known).is_false()
	assert_int(ThreatRules.level_of(facts, C.ENVIRONMENTAL)).is_equal(L.MODERATE)


## The estimates list the visible check categories, Inhabitants only once people are found,
## then Operational; Inhabitants has no cue, so it stays Unknown.
func test_estimates_follow_visible_categories() -> void:
	var cues: Array[Q] = [Q.ANIMALS]
	var hidden: Array[C] = []
	for estimate: PhotoCues.Estimate in PhotoCues.estimates(cues, false):
		hidden.append(estimate.category)
	assert_array(hidden).is_equal(
		[C.ENVIRONMENTAL, C.BIOLOGICAL, C.HOSTILE, C.TECHNOLOGICAL, C.ANOMALOUS, C.OPERATIONAL]
	)
	var shown: Array[PhotoCues.Estimate] = PhotoCues.estimates(cues, true)
	assert_int(shown.size()).is_equal(7)
	assert_int(shown[5].category).is_equal(C.INHABITANTS)
	assert_bool(shown[5].is_known).is_false()


## Worlds with the same cues get the same estimates, and a world's cues never change.
func test_estimates_from_cues_alone_and_deterministic() -> void:
	for index: int in 200:
		var id := StringName("world_%04d" % index)
		var facts := WorldFactRules.derive(id, index % 9 == 0)
		var cues: Array[Q] = PhotoCues.cues_of(facts)
		assert_array(PhotoCues.cues_of(WorldFactRules.derive(id, index % 9 == 0))).is_equal(cues)
		var copy: Array[Q] = cues.duplicate()
		for category: C in C.values():
			var one: PhotoCues.Estimate = PhotoCues.estimate(cues, category)
			var two: PhotoCues.Estimate = PhotoCues.estimate(copy, category)
			assert_array([two.is_known, two.low, two.high, two.is_certain]).is_equal(
				[one.is_known, one.low, one.high, one.is_certain]
			)
		if facts.is_guarded:
			assert_bool(PhotoCues.estimate(cues, C.HOSTILE).is_certain).is_true()


## Over derived worlds (some guarded), every known estimate's bottom is at or below the true
## level, always; a true level above the top comes only from HIDDEN_REASONS.
func test_estimates_never_overstate() -> void:
	for index: int in 600:
		var facts := WorldFactRules.derive(StringName("world_%05d" % index), index % 11 == 0)
		var cues: Array[Q] = PhotoCues.cues_of(facts)
		for estimate: PhotoCues.Estimate in PhotoCues.estimates(cues, true):
			if not estimate.is_known:
				continue
			var truth: ThreatRules.Assessment = ThreatRules.assess(facts, estimate.category)
			var message: String = (
				"world %d %s cues %s: true %d, estimate %d..%d, reasons %s"
				% [
					index,
					estimate.category,
					cues,
					truth.level,
					estimate.low,
					estimate.high,
					truth.reasons
				]
			)
			assert_int(truth.level).override_failure_message(message).is_greater_equal(estimate.low)
			if truth.level <= estimate.high:
				continue
			var found: Dictionary[StringName, int] = ThreatReasons.findings(
				facts, estimate.category
			)
			for key: StringName in found:
				if found[key] > estimate.high:
					assert_array(HIDDEN_REASONS).override_failure_message(message).contains([key])
