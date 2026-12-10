## Tests for the early-game fixes of the owner's playtest of 2026-12-10 on the real new start:
## the liaison's second call issues the first-trip request (dial, send a team, send a report),
## each step ticks from the state, and the first two requests pay $2M each against a $4M
## start; the first world's dial needs less charge; soldiers are on the first list.
## Bible: docs/content/location-record.md section 1
extends GdUnitTestSuite

const EXCAVATION: StringName = &"conv_committee_excavation"
const FIRST_TRIP: StringName = &"request_first_trip"
const OPENING: StringName = &"request_opening"
const REWARD_K: int = 2000

var _state: GameState


func before_test() -> void:
	TranslationServer.set_locale("en")
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_state = GameState.new_game(3, defs.balance)
	GameSetup.build_new(_state, defs)


func _room(def_id: StringName) -> RoomState:
	for room: RoomState in _state.base.rooms:
		if room.def_id == def_id:
			return room
	return null


func _hear(conversation: StringName) -> void:
	ConversationRules.start(_state, conversation, &"phone", &"")
	ConversationDriver.play(_state)


func _do_checklist() -> void:
	_room(StartingBase.PLANT_DEF).powered_on = true
	_state.base.add_room(StartingBase.CAPACITOR_BANK_DEF, 1, Vector2i(14, 8))
	var person := PersonState.new()
	person.id = &"p1"
	person.room_id = _room(OpeningChecklist.CONTROL_DEF).id
	_state.staff.people.append(person)


func _report_paid() -> void:
	var paid := ReportedFindings.Paid.new()
	paid.kind = "animals"
	paid.percent = 100
	_state.worlds.reported.record(ScriptedTrip.WORLD_ID, "animals", paid)


func test_a_new_game_starts_with_four_million() -> void:
	assert_int(_state.budget.funds_k).is_equal(4000)


func test_the_opening_request_pays_two_million() -> void:
	_hear(OpeningChecklist.BRIEFING)
	var before: int = _state.budget.funds_k
	_do_checklist()
	RequestRules.check_all(_state)
	var record: RequestRecord = _state.requests.items[0]
	assert_int(record.state).is_equal(RequestRecord.RequestState.FULFILLED)
	assert_int(_state.budget.funds_k - before).is_equal(REWARD_K)


func test_the_second_call_issues_the_first_trip_request() -> void:
	_hear(OpeningChecklist.BRIEFING)
	_do_checklist()
	RequestRules.check_all(_state)
	_hear(EXCAVATION)
	var record: RequestRecord = RequestRules.open_instance(_state, FIRST_TRIP)
	assert_object(record).is_not_null()
	assert_int(record.state).is_equal(RequestRecord.RequestState.ACTIVE)
	var def: RequestDef = _state.request_defs[FIRST_TRIP]
	var lines: Array[String] = RequestText.objective_lines(_state, def)
	assert_array(lines).has_size(3)
	assert_str(lines[0]).is_equal("[ ] Dial the address from the photo")
	assert_str(lines[1]).is_equal("[ ] Send a team through")
	assert_str(lines[2]).is_equal("[ ] Send a report on the world")


func test_each_step_ticks_and_the_request_pays_once_all_hold() -> void:
	_hear(OpeningChecklist.BRIEFING)
	_do_checklist()
	RequestRules.check_all(_state)
	_hear(EXCAVATION)
	var record: RequestRecord = RequestRules.open_instance(_state, FIRST_TRIP)
	var before: int = _state.budget.funds_k
	_state.worlds.statuses[ScriptedTrip.WORLD_ID] = WorldsState.WorldStatus.LOCKED
	assert_bool(ScriptedTrip.is_step_done(_state, ScriptedTrip.DIAL)).is_true()
	assert_bool(ScriptedTrip.is_step_done(_state, ScriptedTrip.TEAM)).is_false()
	_state.flags[ScriptedTrip.DONE_FLAG] = true
	assert_bool(ScriptedTrip.is_step_done(_state, ScriptedTrip.TEAM)).is_true()
	RequestRules.check_all(_state)
	assert_int(record.state).is_equal(RequestRecord.RequestState.ACTIVE)
	_report_paid()
	assert_bool(ScriptedTrip.is_step_done(_state, ScriptedTrip.REPORT)).is_true()
	RequestRules.check_all(_state)
	assert_int(record.state).is_equal(RequestRecord.RequestState.FULFILLED)
	assert_int(_state.budget.funds_k - before).is_equal(REWARD_K)


func test_the_first_world_needs_less_charge() -> void:
	var galaxy: GalaxyCatalogue = _state.galaxy
	var origin: int = galaxy.home().origin_glyph
	var sill: GateAddress = galaxy.address_of(ScriptedTrip.WORLD_ID, origin)
	var other: GateAddress = galaxy.address_of(&"world_hearth", origin)
	var full: float = EnergyMath.lock_energy_mwh(
		sill, galaxy.home().position_ly, galaxy.anchors_ly(), _state.balance
	)
	assert_bool(GateQueries.is_first_world(_state, sill)).is_true()
	assert_bool(GateQueries.is_first_world(_state, other)).is_false()
	var expected: float = full * GateQueries.FIRST_WORLD_CHARGE_PCT / 100.0
	assert_float(GateQueries.lock_energy_mwh(_state, sill)).is_equal_approx(expected, 0.001)
	assert_float(GateQueries.lock_energy_mwh(_state, sill)).is_less(
		GateQueries.lock_energy_mwh(_state, other)
	)


func test_soldiers_are_on_the_first_list() -> void:
	var soldiers: int = 0
	for candidate: CandidateState in _state.recruitment.candidates:
		if candidate.role == StartingStaff.SOLDIER:
			soldiers += 1
	assert_int(soldiers).is_equal(2)
