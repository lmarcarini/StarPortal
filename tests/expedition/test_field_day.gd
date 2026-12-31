## Tests for ExpeditionFieldDay: each field day draws and rolls one event, posts its outcome,
## confirms its threat category with the event's reason, and its setbacks injure the roller (a
## medic softens a serious injury), waste the day or miss the check-in.
## Bible: docs/content/m3-beyond-the-ring.md section 4 (Risk model); location-record.md
## sections 3 and 4 (Step 4)
extends GdUnitTestSuite

const ExpeditionFixture := preload("res://tests/expedition/expedition_fixture.gd")
const _SCI: int = ExpeditionState.Purpose.SCIENTIFIC


func _away() -> GameState:
	var game: GameState = ExpeditionFixture.state()
	var plan: ExpeditionState = game.expedition
	ExpeditionFixture.set_trip(game, ExpeditionState.Purpose.SCIENTIFIC, ExpeditionFixture.WORLD_ID)
	plan.departed_tick = 0
	return game


func _person(role: StringName) -> PersonState:
	var person := PersonState.new()
	person.role = role
	person.skill = 3
	return person


func test_each_day_posts_one_event_matching_its_result() -> void:
	var seen: Dictionary[String, int] = {}
	for seed: int in 200:
		var game: GameState = _away()
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var result: String = ExpeditionFieldDay.resolve(game, 0, rng)
		if result.is_empty():
			assert_int(game.expedition.trouble.setback).is_not_equal(FieldEventDef.Setback.WASTED)
			result = ExpeditionFieldDay.land(game, game.expedition.trouble)
		var events: Array[SimEvent] = game.events.drain().filter(
			func(e: SimEvent) -> bool: return e.name == ExpeditionFieldDay.EVENT
		)
		assert_int(events.size()).is_equal(1)
		assert_str(String(events[0].name)).is_equal(String(ExpeditionFieldDay.EVENT))
		var outcome: String = events[0].args[2]
		var event_id: StringName = events[0].args[1]
		assert_object(FieldEvents.find(event_id)).is_not_null()
		seen[outcome] = seen.get(outcome, 0) + 1
		var expected: String = ExpeditionState.DAY_OK
		if outcome == "wasted":
			expected = ExpeditionState.DAY_WASTED
		elif outcome == "missed":
			expected = ExpeditionState.DAY_MISSED
		assert_str(result).is_equal(expected)
		var hurt: int = (
			game.staff.people.filter(func(p: PersonState) -> bool: return p.is_injured()).size()
		)
		# With nobody of the lead profession someone steps in, so an injury always lands on someone.
		assert_str(str(events[0].args[3])).is_not_empty()
		assert_int(hurt).is_equal(1 if outcome in ["light", "serious", "critical"] else 0)
	assert_bool(seen.has(ExpeditionFieldDay.FINDING)).is_true()
	assert_bool(seen.has("light")).is_true()
	assert_bool(seen.has("wasted")).is_true()


func test_setbacks_injure_the_roller() -> void:
	var roller: PersonState = _person(StartingStaff.SOLDIER)
	var members: Array[PersonState] = [roller]
	var light: String = ExpeditionFieldDay._apply_setback(
		FieldEventDef.Setback.LIGHT, roller, members, _SCI
	)
	assert_str(light).is_equal("light")
	assert_int(roller.injury).is_equal(PersonState.Injury.LIGHT)
	ExpeditionFieldDay._apply_setback(FieldEventDef.Setback.SERIOUS, roller, members, _SCI)
	assert_int(roller.injury).is_equal(PersonState.Injury.SERIOUS)
	var other: PersonState = _person(StartingStaff.SOLDIER)
	members = [other]
	var missed: String = ExpeditionFieldDay._apply_setback(
		FieldEventDef.Setback.MISSED, other, members, _SCI
	)
	assert_str(missed).is_equal("missed")
	assert_bool(other.is_injured()).is_false()


func test_contact_takes_one_more_step_off() -> void:
	var contact: int = ExpeditionState.Purpose.CONTACT
	var alone: Array[PersonState] = [_person(StartingStaff.SCIENTIST)]
	var with_medic: Array[PersonState] = [_person(StartingStaff.MEDIC)]
	var s := FieldEventDef.Setback
	assert_int(ExpeditionFieldDay.softened(s.SERIOUS, alone, contact)).is_equal(s.LIGHT)
	assert_int(ExpeditionFieldDay.softened(s.LIGHT, alone, contact)).is_equal(s.WASTED)
	assert_int(ExpeditionFieldDay.softened(s.SERIOUS, with_medic, contact)).is_equal(s.WASTED)
	assert_int(ExpeditionFieldDay.softened(s.MISSED, alone, contact)).is_equal(s.MISSED)
	assert_int(ExpeditionFieldDay.softened(s.LIGHT, alone, _SCI)).is_equal(s.LIGHT)
	var roller: PersonState = alone[0]
	var outcome: String = ExpeditionFieldDay._apply_setback(s.LIGHT, roller, alone, contact)
	assert_str(outcome).is_equal("wasted")
	assert_bool(roller.is_injured()).is_false()


func test_military_eases_soldier_checks_only() -> void:
	var game: GameState = _away()
	var facts: WorldFacts = ExpeditionFixture.ProbeFixture.facts()
	var soldier_event: FieldEventDef = FieldEvents.find(&"stalkers")
	var other_event: FieldEventDef = FieldEvents.find(&"dust_front")
	var plan: ExpeditionState = game.expedition
	var base_soldier: int = FieldCheck.difficulty(soldier_event, facts)
	var base_other: int = FieldCheck.difficulty(other_event, facts)
	assert_int(ExpeditionFieldDay.difficulty(game, plan, soldier_event, facts)).is_equal(
		base_soldier
	)
	plan.purpose = ExpeditionState.Purpose.SURVEY
	assert_int(ExpeditionFieldDay.difficulty(game, plan, soldier_event, facts)).is_equal(
		base_soldier - 1
	)
	assert_int(ExpeditionFieldDay.difficulty(game, plan, other_event, facts)).is_equal(base_other)


func test_medic_turns_serious_into_light() -> void:
	var roller: PersonState = _person(StartingStaff.ENGINEER)
	var members: Array[PersonState] = [roller, _person(StartingStaff.MEDIC)]
	var outcome: String = ExpeditionFieldDay._apply_setback(
		FieldEventDef.Setback.SERIOUS, roller, members, _SCI
	)
	assert_str(outcome).is_equal("light")
	assert_int(roller.injury).is_equal(PersonState.Injury.LIGHT)


func test_day_results_of_outcomes() -> void:
	assert_str(ExpeditionFieldDay._day_result("missed")).is_equal(ExpeditionState.DAY_MISSED)
	assert_str(ExpeditionFieldDay._day_result("wasted")).is_equal(ExpeditionState.DAY_WASTED)
	assert_str(ExpeditionFieldDay._day_result("serious")).is_equal(ExpeditionState.DAY_OK)
	assert_str(ExpeditionFieldDay._day_result("finding")).is_equal(ExpeditionState.DAY_OK)


## Through the real ExpeditionSystem: a Scientific trip's two days each resolve one field event.
func test_system_resolves_one_event_per_field_day() -> void:
	var game: GameState = ExpeditionFixture.state()
	var simulation: Simulation = ExpeditionFixture.simulation(game, true)
	var names: Array[StringName] = []
	simulation.event_posted.connect(
		func(event_name: StringName, _args: Array) -> void: names.append(event_name)
	)
	ExpeditionFixture.ProbeFixture.open(simulation)
	assert_bool(simulation.submit(ExpeditionFixture.survey(game)).is_ok).is_true()
	ExpeditionFixture.advance(simulation, 2 * ExpeditionFixture.DAY + 1)
	var count: int = names.count(ExpeditionFieldDay.EVENT)
	assert_int(count).is_between(1, 2)
	if game.expedition.mode != ExpeditionState.Mode.MISSING:
		assert_int(count).is_equal(2)


## Passed or failed, the event met confirms its category with the event's reason, once.
func test_event_confirms_its_category_with_its_reason() -> void:
	var outcomes: Dictionary[bool, int] = {}
	for seed: int in 60:
		var game: GameState = _away()
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		if ExpeditionFieldDay.resolve(game, 0, rng).is_empty():
			ExpeditionFieldDay.land(game, game.expedition.trouble)
		var args: Array = (
			game
			. events
			. drain()
			. filter(func(e: SimEvent) -> bool: return e.name == ExpeditionFieldDay.EVENT)[0]
			. args
		)
		var event_id: StringName = args[1]
		var def: FieldEventDef = FieldEvents.find(event_id)
		var report: WorldReport = game.worlds.report_of(ExpeditionFixture.WORLD_ID)
		var entry: WorldReport.Entry = report.entry_of(WorldProgress.category_fact(def.category))
		assert_int(entry.confidence).is_equal(WorldReport.Confidence.GOOD)
		assert_array(entry.reasons).is_equal([StringName(def.text_key("REASON"))])
		var passed: bool = args[2] == ExpeditionFieldDay.FINDING
		outcomes[passed] = outcomes.get(passed, 0) + 1
		ExpeditionFieldDay.resolve(game, 1, rng)
		assert_int(entry.reasons.count(StringName(def.text_key("REASON")))).is_equal(1)
	assert_int(outcomes.size()).is_equal(2)


## No trip is blind (M12-02): a world never imaged rolls against its real threat.
func test_an_unknown_world_rolls_its_real_threat() -> void:
	var game: GameState = _away()
	game.worlds.statuses[game.expedition.world_id] = WorldsState.WorldStatus.LOCKED
	var real: WorldFacts = WorldFactRules.facts_for_id(game.galaxy, game.expedition.world_id)
	assert_int(ExpeditionRules.risk_facts(game).threat).is_equal(real.threat)
