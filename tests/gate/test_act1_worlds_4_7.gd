## Acceptance check of M13-04: the 16 authored worlds of depths 4 to 7 (LANTERN to TOLLGATE) and the
## caller's graph (WAYSTATION to SHEAF) against the tables of docs/content/act1-locations.md
## sections 4 and 5. For each world: the threat categories the doc lists sit at exactly the listed
## level and every other category is at most Low; the condition bands (ConditionRules) are exactly
## the Conditions column; the photo shows the key cues; the facts agree with themselves; and no two
## worlds share an address, from any origin. The M13-03 worlds are in test_act1_worlds_0_3.gd.
## Bible: docs/content/act1-locations.md sections 3, 4 and 5
extends GdUnitTestSuite

const SEED: int = 20_261_201
const C := ThreatRules.Category
const L := ThreatRules.Level
const K := KitDef.Condition
const B := KitDef.Band
const P := PhotoCues.Cue
const DialFixture := preload("res://tests/gate/dial_fixture.gd")

## Per world (id without "world_"): "danger" {category: level} for the categories the doc lists
## (a Ring on a canopy is Moderate Environmental, high radiation High Environmental: both follow
## from the Conditions column), "bands" {condition: band} for the conditions that are not Normal,
## "cues" the photo must show, and "guarded" for armed guards at the Ring.
const TABLE: Dictionary = {
	&"lantern":
	{
		"danger": {C.HOSTILE: L.MODERATE, C.ENVIRONMENTAL: L.MODERATE},
		"bands": {K.TERRAIN: B.EXTREME},
		"cues": [P.DENSE_PLANTS, P.ANIMALS, P.RING_SITE],
	},
	&"shrine":
	{
		"danger": {C.ANOMALOUS: L.MODERATE},
		"bands": {},
		"cues": [P.RUINS, P.ODD_LIGHTS, P.ROUGH_GROUND],
	},
	&"caravan":
	{
		"danger": {C.ENVIRONMENTAL: L.HIGH},
		"bands": {K.HEAT: B.EXTREME},
		"cues": [P.HEAT, P.BARE_GROUND, P.RUINS],
	},
	&"spire":
	{
		"danger": {C.ENVIRONMENTAL: L.HIGH},
		"bands": {K.TERRAIN: B.EXTREME, K.AIR: B.HARSH},
		"cues": [P.ROUGH_GROUND, P.RING_SITE, P.RUINS],
	},
	&"echo":
	{
		"danger": {C.ENVIRONMENTAL: L.HIGH, C.ANOMALOUS: L.MODERATE},
		"bands": {K.COLD: B.EXTREME},
		"cues": [P.SNOW_ICE, P.ODD_LIGHTS, P.BARE_GROUND],
	},
	&"harbour":
	{
		"danger": {C.HOSTILE: L.HIGH},
		"bands": {},
		"cues": [P.WATER, P.GUARDS, P.RUINS],
		"guarded": true,
	},
	&"vigil":
	{
		"danger": {C.TECHNOLOGICAL: L.HIGH, C.HOSTILE: L.MODERATE},
		"bands": {},
		"cues": [P.RUINS, P.ANIMALS],
	},
	&"brink":
	{
		"danger": {C.ENVIRONMENTAL: L.HIGH},
		"bands": {K.COLD: B.EXTREME, K.RADIATION: B.EXTREME},
		"cues": [P.SNOW_ICE, P.BARE_GROUND],
	},
	&"crown":
	{
		"danger": {},
		"bands": {K.TERRAIN: B.BEYOND},
		"cues": [P.DENSE_PLANTS, P.WATER, P.RING_SITE],
	},
	&"hearth":
	{
		"danger": {},
		"bands": {},
		"cues": [P.ANIMALS, P.WATER],
	},
	&"cenotaph":
	{
		"danger": {C.ANOMALOUS: L.HIGH, C.ENVIRONMENTAL: L.HIGH},
		"bands": {K.RADIATION: B.EXTREME},
		"cues": [P.RUINS, P.ODD_LIGHTS, P.RING_SITE],
	},
	&"threshold":
	{
		"danger": {},
		"bands": {K.TERRAIN: B.BEYOND},
		"cues": [P.WATER, P.ODD_LIGHTS, P.RING_SITE],
	},
	&"tollgate":
	{
		"danger": {C.HOSTILE: L.HIGH},
		"bands": {},
		"cues": [P.GUARDS, P.ROUGH_GROUND],
		"guarded": true,
	},
	&"waystation":
	{
		"danger": {},
		"bands": {},
		"cues": [P.RUINS, P.WATER, P.FLAT_GROUND],
	},
	&"ford":
	{
		"danger": {C.HOSTILE: L.MODERATE},
		"bands": {},
		"cues": [P.ANIMALS, P.WATER],
	},
	&"kiln":
	{
		"danger": {},
		"bands": {K.HEAT: B.HARSH},
		"cues": [P.HEAT, P.ROUGH_GROUND, P.RUINS],
	},
	&"market":
	{
		"danger": {},
		"bands": {},
		"cues": [P.RUINS, P.FLAT_GROUND],
	},
	&"sheaf":
	{
		"danger": {},
		"bands": {},
		"cues": [P.ANIMALS, P.WATER, P.FLAT_GROUND],
	},
}
## The worlds that carry a name key (the inhabited ones); the rest are codenames only.
const NAMED: Array[StringName] = [&"hearth", &"tollgate", &"sheaf"]
## Every world of M13-03, whose addresses these must not repeat.
const EARLIER: Array[StringName] = [
	&"sill",
	&"lintel",
	&"milestone",
	&"quarry",
	&"furrow",
	&"cistern",
	&"hollow",
	&"weir",
	&"ashfall",
	&"orchard",
	&"stillwater",
	&"mire",
	&"glassfield",
	&"bellworks",
]

var _galaxy: GalaxyCatalogue


func before_test() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_galaxy = GameSetup.build_galaxy(RandomState.derive_seed(SEED, &"galaxy"), defs)


func _facts(id: StringName) -> WorldFacts:
	return WorldFactRules.facts_for_id(_galaxy, StringName("world_%s" % id))


## All 18 worlds exist.
func test_all_worlds_exist() -> void:
	assert_int(TABLE.size()).is_equal(18)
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


## The single threat is the highest listed level (none listed is LOW).
func test_world_threat_matches_doc() -> void:
	for id: StringName in TABLE:
		var highest: int = L.LOW
		var danger: Dictionary = TABLE[id]["danger"]
		for level: int in danger.values():
			highest = maxi(highest, level)
		assert_int(_facts(id).threat).override_failure_message(String(id)).is_equal(
			ThreatRules.to_world_threat(highest as L)
		)


## The condition bands are exactly the Conditions column.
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


## Depth danger: the first Extreme locations are at depth 4, the Beyond ones are CROWN (a sealed
## dome, depth 5) and THRESHOLD (the seabed, depth 6), and the Drone alone can reach them.
func test_beyond_and_extreme_locations() -> void:
	assert_int(_facts(&"crown").ring_site).is_equal(WorldDef.RingSite.SEALED_DOME)
	assert_int(_facts(&"threshold").ring_site).is_equal(WorldDef.RingSite.SEABED)
	for id: StringName in [&"crown", &"threshold"]:
		assert_int(ConditionRules.worst_band(_facts(id))).is_equal(B.BEYOND)
	for id: StringName in [&"lantern", &"caravan", &"spire", &"echo", &"brink", &"cenotaph"]:
		assert_int(ConditionRules.worst_band(_facts(id))).is_equal(B.EXTREME)
	var extremes: int = 0
	for band: int in ConditionRules.bands(_facts(&"brink")):
		extremes += 1 if band == B.EXTREME else 0
	assert_int(extremes).is_equal(2)


## Guards are armed at HARBOUR and TOLLGATE only, and a dial there is a hostile lock.
func test_guards() -> void:
	for id: StringName in TABLE:
		var entry: Dictionary = TABLE[id]
		var expected: bool = entry.get("guarded", false)
		assert_bool(_facts(id).is_guarded).override_failure_message(String(id)).is_equal(expected)
	var address: GateAddress = DialFixture.address_of(_galaxy, &"world_tollgate")
	var answer: Dictionary = DialResolver.resolve(address, _galaxy)
	assert_int(answer["outcome"]).is_equal(DialOutcome.Kind.HOSTILE_LOCK)


## SHEAF is a second Kindred settlement of people, like HEARTH; the others hold none.
func test_kindred_settlements() -> void:
	for id: StringName in [&"hearth", &"sheaf"]:
		var def: WorldDef = Registry.get_def(StringName("world_%s" % id)) as WorldDef
		assert_str(String(def.controller)).is_equal("faction_kindred")
		assert_int(def.life).is_equal(WorldDef.Life.PEOPLE)
	var sheaf: WorldFacts = _facts(&"sheaf")
	assert_int(sheaf.structures).is_equal(WorldDef.Structures.SETTLEMENT)
	for id: StringName in [&"waystation", &"ford", &"kiln", &"market", &"crown"]:
		assert_int(_facts(id).life).override_failure_message(String(id)).is_not_equal(
			WorldDef.Life.PEOPLE
		)


## Every fact set agrees with itself, and only the named worlds carry a name key.
func test_facts_consistent_and_named() -> void:
	for id: StringName in TABLE:
		var facts: WorldFacts = _facts(id)
		(
			assert_array(WorldRecordFactRules.consistency_errors(facts))
			. override_failure_message(String(id))
			. is_empty()
		)
		var def: WorldDef = Registry.get_def(StringName("world_%s" % id)) as WorldDef
		assert_bool(def.name_key.is_empty()).override_failure_message(String(id)).is_equal(
			not NAMED.has(id)
		)


## The 18 worlds and the 14 of M13-03 have 32 different positions and, from every origin glyph,
## 32 different addresses.
func test_addresses_unique() -> void:
	var ids: Array[StringName] = EARLIER.duplicate()
	for id: StringName in TABLE:
		ids.append(id)
	var anchors: Array[Vector3i] = _galaxy.anchors_ly()
	for origin: int in GateAddress.GLYPH_COUNT:
		var seen: Dictionary[String, bool] = {}
		for id: StringName in ids:
			var record: WorldRecord = _galaxy.get_world(StringName("world_%s" % id))
			var key: String = AddressRule.address_of(record.position_ly, anchors, origin).key()
			(
				assert_bool(seen.has(key))
				. override_failure_message("%s from %d" % [id, origin])
				. is_false()
			)
			seen[key] = true
