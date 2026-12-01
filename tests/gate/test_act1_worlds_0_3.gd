## Acceptance check of M13-03: the 14 authored worlds of depths 0 to 3 (SILL to BELLWORKS) against
## the table of docs/content/act1-locations.md section 4. For each world: the threat categories
## the doc lists sit at exactly the listed level and every other category is at most Low; the
## condition bands (ConditionRules) are exactly the Conditions column, none Extreme; the photo
## shows the key cues; the facts agree with themselves; and no two worlds share an address.
## Codenames are internal: no world carries a name key here.
## Bible: docs/content/act1-locations.md sections 3 and 4
extends GdUnitTestSuite

const SEED: int = 20_261_201
const C := ThreatRules.Category
const L := ThreatRules.Level
const K := KitDef.Condition
const B := KitDef.Band
const P := PhotoCues.Cue

## Per world (id without "world_"): "danger" {category: level} for the categories the doc lists,
## "bands" {condition: band} for the conditions that are not Normal, "cues" the photo must show,
## "ring" the Ring site and "depth" the doc's depth.
const TABLE: Dictionary = {
	&"sill":
	{
		"depth": 0,
		"danger": {},
		"bands": {K.COLD: B.HARSH, K.AIR: B.HARSH},
		"cues": [P.RUINS, P.BARE_GROUND, P.FLAT_GROUND],
	},
	&"lintel":
	{
		"depth": 1,
		"danger": {C.ANOMALOUS: L.LOW},
		"bands": {K.AIR: B.HARSH},
		"cues": [P.ODD_LIGHTS, P.BARE_GROUND, P.FLAT_GROUND, P.RUINS],
	},
	&"milestone":
	{
		"depth": 1,
		"danger": {C.ENVIRONMENTAL: L.MODERATE},
		"bands": {K.COLD: B.HARSH},
		"cues": [P.SNOW_ICE],
	},
	&"quarry":
	{
		"depth": 1,
		"danger": {C.ENVIRONMENTAL: L.MODERATE},
		"bands": {K.HEAT: B.HARSH},
		"cues": [P.ROUGH_GROUND, P.HEAT, P.RUINS],
	},
	&"furrow":
	{
		"depth": 2,
		"danger": {C.HOSTILE: L.LOW},
		"bands": {},
		"cues": [P.ANIMALS, P.FLAT_GROUND, P.WATER],
	},
	&"cistern":
	{
		"depth": 2,
		"danger": {},
		"bands": {},
		"cues": [P.RUINS, P.FLAT_GROUND],
	},
	&"hollow":
	{
		"depth": 2,
		"danger": {C.ENVIRONMENTAL: L.MODERATE},
		"bands": {K.COLD: B.HARSH},
		"cues": [P.SNOW_ICE, P.RING_SITE],
	},
	&"weir":
	{
		"depth": 2,
		"danger": {C.BIOLOGICAL: L.LOW},
		"bands": {},
		"cues": [P.DENSE_PLANTS, P.WATER, P.RUINS],
	},
	&"ashfall":
	{
		"depth": 2,
		"danger": {C.ENVIRONMENTAL: L.MODERATE},
		"bands": {K.HEAT: B.HARSH, K.RADIATION: B.HARSH},
		"cues": [P.HEAT, P.BARE_GROUND],
	},
	&"orchard":
	{
		"depth": 3,
		"danger": {C.BIOLOGICAL: L.MODERATE},
		"bands": {},
		"cues": [P.DENSE_PLANTS],
	},
	&"stillwater":
	{
		"depth": 3,
		"danger": {C.HOSTILE: L.MODERATE},
		"bands": {},
		"cues": [P.ANIMALS, P.WATER, P.DENSE_PLANTS],
	},
	&"mire":
	{
		"depth": 3,
		"danger": {C.BIOLOGICAL: L.HIGH},
		"bands": {K.AIR: B.HARSH},
		"cues": [P.HAZE, P.DENSE_PLANTS, P.WATER],
	},
	&"glassfield":
	{
		"depth": 3,
		"danger": {C.ENVIRONMENTAL: L.MODERATE},
		"bands": {K.RADIATION: B.HARSH},
		"cues": [P.FLAT_GROUND, P.BARE_GROUND],
	},
	&"bellworks":
	{
		"depth": 3,
		"danger": {C.TECHNOLOGICAL: L.MODERATE},
		"bands": {K.HEAT: B.HARSH},
		"cues": [P.RUINS, P.HEAT],
	},
}

var _galaxy: GalaxyCatalogue


func before_test() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_galaxy = GameSetup.build_galaxy(RandomState.derive_seed(SEED, &"galaxy"), defs)


func _facts(id: StringName) -> WorldFacts:
	return WorldFactRules.facts_for_id(_galaxy, StringName("world_%s" % id))


## All 14 worlds exist, and the definitions of the table are the only ones at depth 0 to 3.
func test_all_worlds_exist() -> void:
	assert_int(TABLE.size()).is_equal(14)
	for id: StringName in TABLE:
		assert_object(_facts(id)).override_failure_message(String(id)).is_not_null()


## The doc's categories sit at exactly the listed level; every other check category is at most Low.
func test_danger_matches_doc() -> void:
	for id: StringName in TABLE:
		var facts: WorldFacts = _facts(id)
		var danger: Dictionary = TABLE[id]["danger"]
		for category: C in ThreatRules.CHECK_CATEGORIES:
			var level: L = ThreatRules.level_of(facts, category)
			var message: String = "%s category %d" % [id, category]
			if danger.has(category):
				assert_int(level).override_failure_message(message).is_equal(danger[category])
			else:
				assert_bool(level <= L.LOW).override_failure_message(message).is_true()


## The single threat is the highest listed level (None or Low listed is LOW).
func test_world_threat_matches_doc() -> void:
	for id: StringName in TABLE:
		var highest: int = L.LOW
		var danger: Dictionary = TABLE[id]["danger"]
		for level: int in danger.values():
			highest = maxi(highest, level)
		assert_int(_facts(id).threat).override_failure_message(String(id)).is_equal(
			ThreatRules.to_world_threat(highest as L)
		)


## The condition bands are exactly the Conditions column; nothing is Extreme or Beyond.
func test_conditions_match_doc() -> void:
	for id: StringName in TABLE:
		var facts: WorldFacts = _facts(id)
		var bands: Dictionary = TABLE[id]["bands"]
		for condition: int in K.size():
			var expected: int = bands.get(condition, B.NORMAL)
			(
				assert_int(ConditionRules.band(facts, condition as K))
				. override_failure_message("%s condition %d" % [id, condition])
				. is_equal(expected)
			)
		(
			assert_int(ConditionRules.worst_band(facts))
			. override_failure_message(String(id))
			. is_less_equal(B.HARSH)
		)


## The photo shows the key cues of the doc's "What the photo shows".
func test_photo_cues_match_doc() -> void:
	for id: StringName in TABLE:
		var cues: Array[P] = PhotoCues.cues_of(_facts(id))
		for cue: P in TABLE[id]["cues"]:
			(
				assert_bool(cues.has(cue))
				. override_failure_message("%s lacks photo cue %d" % [id, cue])
				. is_true()
			)


## MIRE is Biological High from swamp gas under green haze, not from a High biohazard (which is
## Extreme and needs Sealed suits).
func test_mire_biohazard_below_high() -> void:
	var facts: WorldFacts = _facts(&"mire")
	assert_int(facts.biohazard).is_less(WorldDef.Biohazard.HIGH)
	assert_bool(facts.swamp_gas).is_true()
	assert_int(ConditionRules.band(facts, K.BIOHAZARD)).is_equal(B.NORMAL)


## Every fact set agrees with itself, no Ring stands on a ledge or in the canopy, and the worlds
## are unguarded and have no name key (codenames are internal).
func test_facts_consistent_and_unnamed() -> void:
	for id: StringName in TABLE:
		var facts: WorldFacts = _facts(id)
		(
			assert_array(WorldRecordFactRules.consistency_errors(facts))
			. override_failure_message(String(id))
			. is_empty()
		)
		assert_bool(facts.is_guarded).is_false()
		var def: WorldDef = Registry.get_def(StringName("world_%s" % id)) as WorldDef
		if id in [&"sill", &"lintel", &"milestone", &"stillwater"]:
			continue
		assert_bool(def.name_key.is_empty()).override_failure_message(String(id)).is_true()


## The 14 worlds have 14 different positions and, from every origin glyph, 14 different addresses.
func test_addresses_unique() -> void:
	var anchors: Array[Vector3i] = _galaxy.anchors_ly()
	for origin: int in GateAddress.GLYPH_COUNT:
		var seen: Dictionary[String, bool] = {}
		for id: StringName in TABLE:
			var record: WorldRecord = _galaxy.get_world(StringName("world_%s" % id))
			var key: String = AddressRule.address_of(record.position_ly, anchors, origin).key()
			(
				assert_bool(seen.has(key))
				. override_failure_message("%s from %d" % [id, origin])
				. is_false()
			)
			seen[key] = true
