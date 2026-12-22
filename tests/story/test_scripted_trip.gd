## Tests for the scripted first trip to SILL and the liaison's third call (M14-04): only the
## first team to SILL after the second call is scripted, its field checks never fail, its return
## copies the far log whatever the purpose and lets the third call through, the flag saves, and
## the call asks for reports in both languages.
## Bible: docs/content/location-record.md section 1
extends GdUnitTestSuite

const ExpeditionFixture := preload("res://tests/expedition/expedition_fixture.gd")
const REPORTS: StringName = &"conv_committee_reports"

var _state: GameState


func before_test() -> void:
	TranslationServer.set_locale("en")
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_state = GameState.new_game(3, defs.balance)
	GameSetup.build_new(_state, defs)


func _away(scripted: bool) -> GameState:
	var game: GameState = ExpeditionFixture.state()
	ExpeditionFixture.set_trip(game, ExpeditionState.Purpose.SURVEY, ExpeditionFixture.WORLD_ID)
	game.expedition.departed_tick = 0
	game.expedition.scripted = scripted
	return game


func test_only_sill_after_the_second_call_and_before_the_first_return() -> void:
	assert_bool(ScriptedTrip.applies(_state, ScriptedTrip.WORLD_ID)).is_false()
	_state.flags[ScriptedTrip.CALLED_FLAG] = true
	assert_bool(ScriptedTrip.applies(_state, ScriptedTrip.WORLD_ID)).is_true()
	assert_bool(ScriptedTrip.applies(_state, &"world_lintel")).is_false()
	_state.flags[ScriptedTrip.DONE_FLAG] = true
	assert_bool(ScriptedTrip.applies(_state, ScriptedTrip.WORLD_ID)).is_false()


func test_a_scripted_check_always_passes() -> void:
	var failed: int = 0
	var scripted_failed: int = 0
	for seed: int in 300:
		for scripted: bool in [false, true]:
			var game: GameState = _away(scripted)
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			var result: String = ExpeditionFieldDay.resolve(game, 0, rng)
			if result != ExpeditionState.DAY_OK:
				failed += 1
				scripted_failed += 1 if scripted else 0
	assert_int(failed).is_greater(0)
	assert_int(scripted_failed).is_equal(0)


func test_the_forced_chance_is_one_hundred_percent() -> void:
	var plan := ExpeditionState.new()
	assert_int(FieldCheck.for_trip(plan, 10)).is_equal(10)
	plan.scripted = true
	assert_int(FieldCheck.for_trip(plan, 10)).is_equal(100)
	assert_bool(FieldCheck.succeeds(99, FieldCheck.for_trip(plan, 10))).is_true()


func test_the_return_copies_the_far_log_and_sets_the_flag_whatever_the_purpose() -> void:
	var game: GameState = _away(true)
	var world: StringName = game.expedition.world_id
	assert_bool(game.worlds.is_log_copied(world)).is_false()
	var rng := RandomNumberGenerator.new()
	assert_bool(ExpeditionReturns.apply(game, rng)).is_true()
	assert_bool(game.worlds.is_log_copied(world)).is_true()
	assert_bool(game.flags.get(ScriptedTrip.DONE_FLAG, false)).is_true()


func test_a_scripted_trip_does_not_fail_on_a_wasted_day() -> void:
	var game: GameState = _away(true)
	game.expedition.purpose = ExpeditionState.Purpose.ARCHAEOLOGICAL
	game.expedition.day_results.append(ExpeditionState.DAY_WASTED)
	assert_bool(ExpeditionReturns.apply(game, RandomNumberGenerator.new())).is_true()


func test_an_ordinary_trip_leaves_the_flag_alone() -> void:
	var game: GameState = _away(false)
	ExpeditionReturns.apply(game, RandomNumberGenerator.new())
	assert_bool(game.flags.has(ScriptedTrip.DONE_FLAG)).is_false()


func test_the_scripted_flag_saves_and_clears() -> void:
	var plan := ExpeditionState.new()
	plan.scripted = true
	var back: ExpeditionState = ExpeditionState.from_dict(plan.to_dict())
	assert_bool(back.scripted).is_true()
	assert_bool(ExpeditionState.from_dict({}).scripted).is_false()
	plan.clear()
	assert_bool(plan.scripted).is_false()


func test_the_third_call_waits_for_the_return_and_latches() -> void:
	var committee: FactionDef = _state.faction_defs[&"faction_committee"]
	var def: ConversationDef = Registry.get_def(REPORTS) as ConversationDef
	assert_bool(StoryRules.check_all(_state, def.conditions)).is_false()
	_state.flags[ScriptedTrip.DONE_FLAG] = true
	assert_bool(StoryRules.check_all(_state, def.conditions)).is_true()
	assert_bool(committee.contacts.has(REPORTS)).is_true()
	ConversationRules.start(_state, REPORTS, &"phone", &"")
	ConversationDriver.play(_state)
	assert_bool(StoryRules.check_all(_state, def.conditions)).is_false()


func test_the_call_asks_for_reports_in_both_languages() -> void:
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for line: int in range(1, 5):
			var key: String = "CONV_REPORTS_%d" % line
			var text: String = TranslationServer.translate(key)
			assert_str(text).is_not_equal(key)
	assert_str(TranslationServer.translate("CONV_REPORTS_2")).contains("RELATÓRIO")
	TranslationServer.set_locale("en")
	assert_str(TranslationServer.translate("CONV_REPORTS_2")).contains("REPORT")
