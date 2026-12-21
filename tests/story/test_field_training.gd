## Tests for the field training (owner, 2026-12-21): the liaison's third call rings the tick
## the scripted trip is home, without the Committee's cooldown, and pins four optional requests
## to the board; each is done by a trip of its purpose home after the call, Salvage by finding an
## object and bringing one home, and each pays $400k once.
## Bible: docs/content/location-record.md section 1
extends GdUnitTestSuite

const COMMITTEE: StringName = &"faction_committee"
const SURVEY: StringName = &"request_training_survey"
const SCIENTIFIC: StringName = &"request_training_scientific"
const ARCHAEOLOGICAL: StringName = &"request_training_archaeological"
const SALVAGE: StringName = &"request_training_salvage"
const ALL: Array[StringName] = [SURVEY, SCIENTIFIC, ARCHAEOLOGICAL, SALVAGE]
const WORLD: StringName = &"world_milestone"
const REWARD_K: int = 400
const CALL_TICK: int = 5000

var _state: GameState


func before_test() -> void:
	TranslationServer.set_locale("en")
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_state = GameState.new_game(3, defs.balance)
	GameSetup.build_new(_state, defs)
	_hear(OpeningChecklist.BRIEFING)
	_state.factions.pending.clear()
	_state.flags[OpeningChecklist.EXCAVATION_FLAG] = true
	_state.clock.tick = CALL_TICK


func after_test() -> void:
	TranslationServer.set_locale("en")


func _hear(conversation: StringName) -> void:
	ConversationRules.start(_state, conversation, &"phone", &"")
	ConversationDriver.play(_state)


func _trip(purpose: ExpeditionState.Purpose, ended_tick: int, outcome: String) -> void:
	var page := TripPage.new()
	page.number = _state.expeditions.trips.size() + 1
	page.world_id = WORLD
	page.purpose = purpose
	page.ended_tick = ended_tick
	page.outcome = outcome
	_state.expeditions.trips.append(page)


func _result(request: StringName) -> RequestRecord.RequestState:
	RequestRules.check_all(_state)
	for record: RequestRecord in _state.requests.items:
		if record.request == request:
			return record.state
	return RequestRecord.RequestState.OFFERED


func test_the_call_rings_on_the_tick_the_team_is_home() -> void:
	var system := FactionSystem.new()
	system.tick(_state)
	assert_array(_state.factions.pending).is_empty()
	_state.flags[ScriptedTrip.DONE_FLAG] = true
	system.tick(_state)
	system.tick(_state)
	assert_int(_state.factions.pending.size()).is_equal(1)
	assert_str(String(_state.factions.pending[0].conversation)).is_equal(
		String(ScriptedTrip.REPORTS)
	)
	_state.factions.pending.clear()
	_hear(ScriptedTrip.REPORTS)
	system.tick(_state)
	assert_array(_state.factions.pending).is_empty()


func test_the_call_pins_four_optional_requests() -> void:
	_hear(ScriptedTrip.REPORTS)
	for id: StringName in ALL:
		var record: RequestRecord = RequestRules.open_instance(_state, id)
		assert_object(record).is_not_null()
		assert_int(record.state).is_equal(RequestRecord.RequestState.ACTIVE)
		assert_int(record.deadline_tick).is_equal(-1)
		assert_bool(RequestBoardRules.is_order(_state, record)).is_false()
	var accepted: Array[RequestRecord] = RequestBoardRules.cards(_state, RequestBoardRules.ACCEPTED)
	var ids: Array[StringName] = []
	for record: RequestRecord in accepted:
		ids.append(record.request)
	assert_array(ids).is_equal(ALL)


func test_each_trip_does_its_own_request_and_pays_once() -> void:
	_hear(ScriptedTrip.REPORTS)
	var trips: Dictionary[StringName, ExpeditionState.Purpose] = {
		SURVEY: ExpeditionState.Purpose.SURVEY,
		SCIENTIFIC: ExpeditionState.Purpose.SCIENTIFIC,
		ARCHAEOLOGICAL: ExpeditionState.Purpose.ARCHAEOLOGICAL,
	}
	for id: StringName in trips:
		var before: int = _state.budget.funds_k
		assert_int(_result(id)).is_equal(RequestRecord.RequestState.ACTIVE)
		_trip(trips[id], CALL_TICK + 10, "success")
		assert_int(_result(id)).is_equal(RequestRecord.RequestState.FULFILLED)
		RequestRules.check_all(_state)
		assert_int(_state.budget.funds_k - before).is_equal(REWARD_K)
	assert_int(_result(SALVAGE)).is_equal(RequestRecord.RequestState.ACTIVE)


func test_the_scripted_trip_and_failed_trips_do_not_count() -> void:
	_trip(ExpeditionState.Purpose.SURVEY, CALL_TICK, "success")
	_hear(ScriptedTrip.REPORTS)
	_trip(ExpeditionState.Purpose.SURVEY, CALL_TICK + 10, "early")
	_trip(ExpeditionState.Purpose.SURVEY, CALL_TICK + 10, "failed")
	_trip(ExpeditionState.Purpose.SURVEY, -1, "away")
	assert_int(_result(SURVEY)).is_equal(RequestRecord.RequestState.ACTIVE)


func test_salvage_is_an_object_found_then_brought_home() -> void:
	_hear(ScriptedTrip.REPORTS)
	var def: RequestDef = _state.request_defs[SALVAGE]
	assert_str(RequestText.objective_lines(_state, def)[0]).starts_with("[ ]")
	_state.worlds.targets.raise(WORLD, &"bronze_pegs", TargetStates.State.RECOVERABLE)
	assert_str(RequestText.objective_lines(_state, def)[0]).starts_with("[x]")
	assert_int(_result(SALVAGE)).is_equal(RequestRecord.RequestState.ACTIVE)
	_state.worlds.targets.raise(WORLD, &"bronze_pegs", TargetStates.State.RECOVERED)
	assert_int(_result(SALVAGE)).is_equal(RequestRecord.RequestState.FULFILLED)


func test_the_training_survives_a_save() -> void:
	_hear(ScriptedTrip.REPORTS)
	var data: Dictionary = JSON.parse_string(JSON.stringify(_state.to_dict()))
	var loaded: GameState = GameState.from_dict(data)
	assert_bool(FieldTraining.is_done(loaded, &"survey")).is_false()
	var page := TripPage.new()
	page.purpose = ExpeditionState.Purpose.SURVEY
	page.outcome = "success"
	page.ended_tick = CALL_TICK + 1
	loaded.expeditions.trips.append(page)
	assert_bool(FieldTraining.is_done(loaded, &"survey")).is_true()


func test_every_line_and_text_is_real_in_both_languages() -> void:
	for id: StringName in ALL:
		var def: RequestDef = _state.request_defs[id]
		var keys: Array[StringName] = [def.title_key, def.text_key]
		for condition: ConditionDef in def.objective:
			assert_bool((condition as FieldTrainingCondition).line in FieldTraining.LINES).is_true()
			keys.append(condition.reason_key())
		for key: StringName in keys:
			TranslationServer.set_locale("en")
			var english: String = TranslationServer.translate(key)
			TranslationServer.set_locale("pt_BR")
			var portuguese: String = TranslationServer.translate(key)
			assert_str(english).is_not_equal(String(key))
			assert_str(portuguese).is_not_equal(english)
			assert_str(portuguese).not_contains("[EN]")


func test_the_card_says_what_to_do_on_hover() -> void:
	_hear(ScriptedTrip.REPORTS)
	var record: RequestRecord = RequestRules.open_instance(_state, SURVEY)
	var hover: String = RequestText.help(_state, _state.request_defs[SURVEY], record)
	assert_str(hover).contains("soldier")
	assert_str(hover).contains("[ ] Complete a Survey")
	assert_str(hover).contains("$400k")
	for line: String in hover.split("\n"):
		assert_int(line.length()).is_less_equal(RequestText.HELP_CHARS)
