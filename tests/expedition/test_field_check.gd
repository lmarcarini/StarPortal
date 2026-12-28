## Tests for FieldCheck and FieldEvents: the check formula, its clamps, the difficulty (base
## plus the category's real level), a simulated success rate, the roller and its backups (+5%
## each, M10-07), and the pool of 19 events by threat category with texts.
## Bible: docs/content/m3-beyond-the-ring.md section 4 (Risk model); m10-many-teams.md section 4;
## location-record.md section 3
extends GdUnitTestSuite

const TABLE: String = "res://localization/gate.csv"


## A calm world: every check category at None.
func _calm() -> WorldFacts:
	var facts := WorldFacts.new()
	facts.atmosphere = WorldDef.Atmosphere.BREATHABLE
	facts.temperature_c = 15
	facts.temperature_coldest_c = 5
	facts.temperature_hottest_c = 25
	facts.gravity_percent = 100
	facts.terrain = WorldDef.Terrain.FLAT
	return facts


func _person(role: StringName, skill: int) -> PersonState:
	var person := PersonState.new()
	person.id = StringName("p_%s_%d" % [role, skill])
	person.role = role
	person.skill = skill
	return person


func test_chance_formula_and_clamps() -> void:
	assert_int(FieldCheck.chance(2, 2)).is_equal(50)
	assert_int(FieldCheck.chance(3, 2)).is_equal(65)
	assert_int(FieldCheck.chance(1, 3)).is_equal(20)
	assert_int(FieldCheck.chance(4, 1)).is_equal(95)
	assert_int(FieldCheck.chance(0, 4)).is_equal(10)
	assert_int(FieldCheck.chance(1, 4)).is_equal(10)


## Difficulty is the base plus the category's real level (None 0 .. High 3).
func test_difficulty_is_base_plus_the_one_threat_level() -> void:
	var scree: FieldEventDef = FieldEvents.find(&"loose_scree")
	var stalkers: FieldEventDef = FieldEvents.find(&"stalkers")
	var facts: WorldFacts = _calm()
	assert_int(FieldCheck.difficulty(scree, facts)).is_equal(
		scree.difficulty + ThreatRules.highest_level(facts)
	)
	facts.terrain = WorldDef.Terrain.MOUNTAINOUS
	var level: int = ThreatRules.highest_level(facts)
	assert_int(level).is_greater(ThreatRules.Level.NONE)
	assert_int(FieldCheck.difficulty(scree, facts)).is_equal(scree.difficulty + level)
	# A Hostile event on a world whose only danger is the terrain uses the same one level.
	assert_int(FieldCheck.difficulty(stalkers, facts)).is_equal(stalkers.difficulty + level)
	facts.radiation = WorldDef.Radiation.HIGH
	facts.animals = WorldDef.Animals.LARGE
	level = ThreatRules.highest_level(facts)
	assert_int(level).is_equal(ThreatRules.Level.HIGH)
	assert_int(FieldCheck.difficulty(scree, facts)).is_equal(scree.difficulty + 3)
	assert_int(FieldCheck.difficulty(stalkers, facts)).is_equal(stalkers.difficulty + 3)


## Each category's lead profession rolls its events.
func test_lead_professions() -> void:
	var c := ThreatRules.Category
	assert_str(FieldEventDef.lead_role(c.ENVIRONMENTAL)).is_equal(StartingStaff.ENGINEER)
	assert_str(FieldEventDef.lead_role(c.TECHNOLOGICAL)).is_equal(StartingStaff.ENGINEER)
	assert_str(FieldEventDef.lead_role(c.BIOLOGICAL)).is_equal(StartingStaff.MEDIC)
	assert_str(FieldEventDef.lead_role(c.HOSTILE)).is_equal(StartingStaff.SOLDIER)
	assert_str(FieldEventDef.lead_role(c.ANOMALOUS)).is_equal(StartingStaff.SCIENTIST)
	assert_str(FieldEventDef.lead_role(c.INHABITANTS)).is_equal(StartingStaff.ANALYST)
	assert_int(FieldEventDef.LEAD_ROLES.size()).is_equal(c.size())
	for def: FieldEventDef in FieldEvents.all():
		assert_str(def.role).is_equal(FieldEventDef.lead_role(def.category))


## 20000 seeded rolls land within 1.5 points of the formula's chance.
func test_simulated_success_rate_matches_formula() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 231
	for case: Vector2i in [Vector2i(3, 2), Vector2i(1, 4), Vector2i(5, 1), Vector2i(2, 3)]:
		var percent: int = FieldCheck.chance(case.x, case.y)
		var passed: int = 0
		for index: int in 20000:
			passed += int(FieldCheck.succeeds(rng.randi_range(0, 99), percent))
		assert_float(passed / 200.0).is_between(percent - 1.5, percent + 1.5)


func test_roller_is_best_in_role_and_serious_counts_as_one() -> void:
	var weak: PersonState = _person(StartingStaff.SOLDIER, 2)
	var strong: PersonState = _person(StartingStaff.SOLDIER, 3)
	var members: Array[PersonState] = [weak, strong, _person(StartingStaff.SCIENTIST, 5)]
	assert_object(FieldCheck.roller(members, StartingStaff.SOLDIER)).is_same(strong)
	InjuryRules.injure(strong, PersonState.Injury.SERIOUS)
	assert_object(FieldCheck.roller(members, StartingStaff.SOLDIER)).is_same(weak)
	assert_int(FieldCheck.skill_of(strong)).is_equal(1)
	assert_object(FieldCheck.roller(members, StartingStaff.MEDIC)).is_null()
	assert_int(FieldCheck.skill_of(null)).is_equal(0)


func test_backups_add_five_percent_each_within_bounds() -> void:
	assert_int(FieldCheck.chance(2, 2, 1)).is_equal(55)
	assert_int(FieldCheck.chance(2, 2, 3)).is_equal(65)
	assert_int(FieldCheck.chance(4, 1, 2)).is_equal(95)
	assert_int(FieldCheck.chance(0, 4, 1)).is_equal(10)
	assert_int(FieldCheck.chance(0, 2, 2)).is_equal(30)
	assert_int(FieldCheck.chance(2, 2, -1)).is_equal(50)


func test_backups_are_the_others_of_the_role_but_the_seriously_hurt() -> void:
	var best: PersonState = _person(StartingStaff.SOLDIER, 4)
	var second: PersonState = _person(StartingStaff.SOLDIER, 2)
	var third: PersonState = _person(StartingStaff.SOLDIER, 1)
	var members: Array[PersonState] = [best, second, third, _person(StartingStaff.MEDIC, 3)]
	var roller: PersonState = FieldCheck.roller(members, StartingStaff.SOLDIER)
	assert_int(FieldCheck.backups(members, StartingStaff.SOLDIER, roller)).is_equal(2)
	InjuryRules.injure(third, PersonState.Injury.LIGHT)
	assert_int(FieldCheck.backups(members, StartingStaff.SOLDIER, roller)).is_equal(2)
	InjuryRules.injure(second, PersonState.Injury.SERIOUS)
	assert_int(FieldCheck.backups(members, StartingStaff.SOLDIER, roller)).is_equal(1)
	assert_int(FieldCheck.backups(members, StartingStaff.SCIENTIST, null)).is_equal(0)
	assert_int(FieldCheck.backups(members, StartingStaff.MEDIC, members[3])).is_equal(0)


## Owner, 2026-12-28: someone weak beats nobody, and even the untrained have a chance.
func test_the_weakest_specialist_beats_someone_untrained_at_every_difficulty() -> void:
	var lowest: int = FieldCheck.UNTRAINED_MIN_PERCENT
	for difficulty: int in range(0, 8):
		var untrained: int = FieldCheck.chance(0, difficulty, 0, lowest)
		assert_int(untrained).is_greater(0)
		assert_int(FieldCheck.chance(1, difficulty)).is_greater(untrained)


func test_one_of_the_least_hurt_steps_in() -> void:
	var rng := RandomNumberGenerator.new()
	var hurt: PersonState = _person(StartingStaff.SOLDIER, 5)
	InjuryRules.injure(hurt, PersonState.Injury.LIGHT)
	var members: Array[PersonState] = [
		hurt, _person(StartingStaff.MEDIC, 1), _person(StartingStaff.ANALYST, 1)
	]
	var seen: Dictionary[PersonState, bool] = {}
	for index: int in 50:
		seen[FieldCheck.stand_in(members, rng)] = true
	assert_int(seen.size()).is_equal(2)
	assert_bool(seen.has(hurt)).is_false()
	assert_object(FieldCheck.stand_in([hurt], rng)).is_same(hurt)
	assert_object(FieldCheck.stand_in([], rng)).is_null()


func test_pool_of_events_with_valid_rules() -> void:
	var events: Array[FieldEventDef] = FieldEvents.all()
	assert_int(events.size()).is_equal(19)
	var per_category: Dictionary[int, int] = {}
	for def: FieldEventDef in events:
		assert_int(def.difficulty).is_between(
			FieldEventDef.MIN_DIFFICULTY, FieldEventDef.MAX_DIFFICULTY
		)
		assert_bool(def.purposes.is_empty()).is_true()
		if def.setback == FieldEventDef.Setback.SERIOUS:
			assert_int(def.difficulty).override_failure_message(def.id).is_equal(3)
		per_category[def.category] = per_category.get(def.category, 0) + 1
	for category: int in [0, 1, 2, 3, 4]:
		assert_int(per_category.get(category, 0)).is_greater_equal(3)
	assert_bool(per_category.has(ThreatRules.Category.INHABITANTS)).is_false()
	assert_bool(events.any(func(d: FieldEventDef) -> bool: return d.is_mild())).is_true()


## Every need is a real reason of the event's category somewhere: a reason key ThreatReasons
## can give (has a translation).
func test_needs_are_threat_reasons() -> void:
	for def: FieldEventDef in FieldEvents.all():
		for need: StringName in def.needs:
			assert_str(String(need)).starts_with("THREAT_REASON_")
			assert_str(TranslationServer.translate(need)).is_not_equal(String(need))


## A calm world gets only mild events; a world with a category gets that category's fitting
## events; a need missing on the world keeps its event out.
func test_pool_follows_the_world_categories() -> void:
	var calm: WorldFacts = _calm()
	for objective: int in ExpeditionState.Purpose.values().slice(1):
		var pool: Array[FieldEventDef] = FieldEvents.pool(objective, calm)
		assert_bool(pool.is_empty()).is_false()
		assert_bool(pool.all(func(d: FieldEventDef) -> bool: return d.is_mild())).is_true()
	var cold: WorldFacts = _calm()
	cold.temperature_c = -30
	var ids: Array = FieldEvents.pool(0, cold).map(
		func(d: FieldEventDef) -> StringName: return d.id
	)
	assert_array(ids).contains_exactly_in_any_order([&"rough_going", &"whiteout", &"thin_ice"])
	cold.anomaly = WorldDef.Anomaly.FAINT
	ids = FieldEvents.pool(0, cold).map(func(d: FieldEventDef) -> StringName: return d.id)
	assert_array(ids).contains([&"false_bearings", &"signal_ghost"])
	assert_array(ids).not_contains([&"time_slip"])


## The draw is seeded, never empty, and favours the higher category.
func test_draw_weights_categories_by_level() -> void:
	var facts: WorldFacts = _calm()
	facts.anomaly = WorldDef.Anomaly.FAINT
	facts.animals = WorldDef.Animals.LARGE
	var rng := RandomNumberGenerator.new()
	rng.seed = 634
	var counts: Dictionary[int, int] = {}
	for index: int in 3000:
		var def: FieldEventDef = FieldEvents.draw(0, facts, rng)
		counts[def.category] = counts.get(def.category, 0) + 1
	assert_int(counts.size()).is_equal(2)
	var hostile: int = counts[ThreatRules.Category.HOSTILE]
	assert_float(hostile / 3000.0).is_between(0.62, 0.71)
	var first := RandomNumberGenerator.new()
	first.seed = 9
	var second := RandomNumberGenerator.new()
	second.seed = 9
	for index: int in 20:
		assert_object(FieldEvents.draw(0, facts, first)).is_same(FieldEvents.draw(0, facts, second))


func test_every_event_has_texts_in_en_and_pt_br() -> void:
	var texts: Dictionary[String, PackedStringArray] = {}
	var file := FileAccess.open(TABLE, FileAccess.READ)
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() == 3:
			texts[row[0]] = row
	for def: FieldEventDef in FieldEvents.all():
		for part: String in FieldEvents.TEXT_PARTS:
			var key: String = def.text_key(part)
			assert_bool(texts.has(key)).override_failure_message(key).is_true()
			if texts.has(key):
				assert_str(texts[key][1]).is_not_empty()
				assert_str(texts[key][2]).is_not_empty()
