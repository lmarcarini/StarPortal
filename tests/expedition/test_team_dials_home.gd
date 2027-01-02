## Tests for a team in trouble that opens its own Ring and calls for a decision (FieldTrouble, owner
## 2026-12-31): it calls before anyone is hurt when the base has the Ring radio and its Ring is
## free, the answers work over that call, and a call missed, shut out or impossible leaves the team
## to its luck.
## Bible: docs/content/m3-beyond-the-ring.md section 4 (Trouble during the day)
extends GdUnitTestSuite

## Answers of the call, by place.
enum Answer { WAIT_OUT, LEAVE_IT, COME_HOME, TAKE_RISK }

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const RescueFixture := preload("res://tests/expedition/rescue_fixture.gd")
const DAY: int = TimeMath.TICKS_PER_DAY

var _state: GameState
var _plan: ExpeditionState
var _simulation: Simulation
var _setback: FieldEventDef.Setback = FieldEventDef.Setback.LIGHT
var _draws: int = 0


func before_test() -> void:
	_state = Fixture.state()
	_state.flags[ResearchPerks.RING_RADIO] = true
	for id: StringName in [FieldTrouble.CONVERSATION, FieldTrouble.RING_CONVERSATION]:
		_state.conversation_defs[id] = load("res://data/conversations/%s.tres" % id)
	_draws = 0
	_setback = FieldEventDef.Setback.LIGHT
	_simulation = Fixture.simulation(_state)
	for system: SimSystem in _simulation._systems:
		if system is ExpeditionSystem:
			(system as ExpeditionSystem).resolve_day = _go_wrong


# The first event of the trip goes wrong for the leader with [member _setback]; later ones pass.
func _go_wrong(state: GameState, _day: int, _rng: RandomNumberGenerator) -> String:
	_draws += 1
	if _draws > 1:
		return ExpeditionState.DAY_OK
	var plan: ExpeditionState = state.expedition
	var leader: PersonState = state.staff.find_person(plan.leader_id)
	var trouble: HeldTrouble = HeldTrouble.create(&"loose_scree", _setback, leader)
	if FieldTrouble.is_held(state, plan, _setback):
		FieldTrouble.hold(state, plan, trouble)
		return ""
	return ExpeditionFieldDay.land(state, trouble)


# Sends a team, closes the portal and runs until the day's event comes.
func _strike() -> void:
	RescueFixture.send(_simulation)
	_plan = _state.expedition
	_simulation.submit(CloseWormholeCommand.new())
	Fixture.advance(_simulation, FieldTrouble.strikes_at(_plan) - _state.clock.tick + 1)


func _hurt() -> int:
	return TeamHealth.hurt(_state, _plan).size()


func _is_called() -> bool:
	var active: ActiveConversation = _state.conversations.active
	return active != null and active.conversation == FieldTrouble.RING_CONVERSATION


func _answer(index: int) -> void:
	assert_bool(_simulation.submit(AnswerIncomingCommand.new()).is_ok).is_true()
	assert_bool(_is_called()).is_true()
	for guard: int in 20:
		var active: ActiveConversation = _state.conversations.active
		if active == null:
			return
		var next: Command = AdvanceConversationCommand.new()
		if active.phase == ActiveConversation.Phase.CHOICE:
			next = ChooseOptionCommand.new(index)
		assert_bool(_simulation.submit(next).is_ok).is_true()


func test_it_opens_its_own_ring_before_anyone_is_hurt() -> void:
	_strike()
	assert_object(IncomingCalls.team(_state)).is_same(_plan)
	assert_str(String(IncomingCalls.origin(_state))).is_equal(String(_plan.world_id))
	assert_int(_hurt()).is_equal(0)
	var stored: float = _state.power.stored_mwh
	assert_bool(_simulation.submit(AnswerIncomingCommand.new()).is_ok).is_true()
	assert_bool(_is_called()).is_true()
	assert_float(_state.power.stored_mwh).is_equal(stored)
	assert_int(_plan.heard_tick).is_equal(_state.clock.tick)
	assert_str(_state.conversations.active.voice).ends_with("/loose_scree")
	assert_array(TeamContactRules.open_orders(_state)).contains_exactly(
		[
			TeamContactRules.Order.STAY_LONGER,
			TeamContactRules.Order.LEAVE_IT,
			TeamContactRules.Order.COME_HOME,
			TeamContactRules.Order.TAKE_RISK
		]
	)


func test_waiting_it_out_costs_a_day_and_the_ring_closes() -> void:
	_strike()
	var due: int = TeamContactRules.due_tick_of(_plan)
	_answer(Answer.WAIT_OUT)
	assert_object(_plan.trouble).is_null()
	assert_int(TeamContactRules.due_tick_of(_plan)).is_equal(due + DAY)
	assert_int(_state.gate.mode).is_equal(GateState.RingMode.IDLE)
	assert_int(_state.expeditions.caller_number).is_equal(0)
	assert_int(_hurt()).is_equal(0)


func test_leaving_it_wastes_the_day_and_the_ring_closes() -> void:
	_strike()
	_answer(Answer.LEAVE_IT)
	assert_str(_plan.today).is_equal(ExpeditionState.DAY_WASTED)
	assert_int(_state.gate.mode).is_equal(GateState.RingMode.IDLE)
	assert_int(_hurt()).is_equal(0)


func test_a_risk_is_told_before_the_teams_ring_closes() -> void:
	_strike()
	_plan.trouble.chance = 0
	_answer(Answer.TAKE_RISK)
	Fixture.advance(_simulation, 1)
	assert_int(_hurt()).is_equal(1)
	assert_int(_plan.heard_hurt.size()).is_equal(1)
	assert_int(_state.gate.mode).is_equal(GateState.RingMode.IDLE)


func test_coming_home_walks_through_the_teams_own_ring() -> void:
	_strike()
	var people: Array[StringName] = _plan.member_ids()
	_answer(Answer.COME_HOME)
	Fixture.advance(_simulation, 2)
	assert_bool(_state.expedition.is_out()).is_false()
	for person_id: StringName in people:
		assert_bool(_state.staff.find_person(person_id).is_injured()).is_false()
	Fixture.advance(_simulation, TeamContactRules.RETURN_TICKS + 1)
	assert_int(_state.gate.mode).is_equal(GateState.RingMode.IDLE)


func test_a_missed_call_leaves_the_team_to_its_luck() -> void:
	_strike()
	assert_bool(_simulation.submit(IgnoreIncomingCommand.new()).is_ok).is_true()
	Fixture.advance(_simulation, 1)
	assert_int(_hurt()).is_equal(1)
	assert_object(_plan.trouble).is_null()
	assert_bool(_state.gate.has_incoming()).is_false()


func test_a_closed_shutter_counts_as_a_missed_call() -> void:
	_strike()
	_state.gate.shutter = GateState.Shutter.CLOSED
	IncomingCalls.resolve(_state)
	Fixture.advance(_simulation, 1)
	assert_int(_hurt()).is_equal(1)
	assert_int(_plan.shut_out).is_equal(0)
	assert_bool(_plan.is_at_ring()).is_false()


func test_a_talk_with_no_order_ends_the_call_and_the_setback_lands() -> void:
	_strike()
	_simulation.submit(AnswerIncomingCommand.new())
	ConversationRules.end_link(_state, true)
	_simulation.submit(AdvanceConversationCommand.new())
	Fixture.advance(_simulation, 1)
	assert_int(_hurt()).is_equal(1)
	assert_int(_state.gate.mode).is_equal(GateState.RingMode.IDLE)


func test_a_busy_ring_or_no_radio_brings_no_call() -> void:
	RescueFixture.send(_simulation)
	_plan = _state.expedition
	assert_bool(FieldTrouble.can_dial(_state, _plan)).is_false()
	_simulation.submit(CloseWormholeCommand.new())
	assert_bool(FieldTrouble.can_dial(_state, _plan)).is_true()
	_state.flags.erase(ResearchPerks.RING_RADIO)
	Fixture.advance(_simulation, FieldTrouble.strikes_at(_plan) - _state.clock.tick + 1)
	assert_int(_hurt()).is_equal(1)
	assert_bool(_state.gate.has_incoming()).is_false()


func test_a_team_about_to_be_cut_off_dials_once() -> void:
	_setback = FieldEventDef.Setback.MISSED
	_strike()
	assert_object(IncomingCalls.team(_state)).is_same(_plan)
	_simulation.submit(IgnoreIncomingCommand.new())
	Fixture.advance(_simulation, 5)
	assert_bool(_state.gate.has_incoming()).is_false()
	assert_object(_plan.trouble).is_not_null()
	assert_int(_plan.mode).is_equal(ExpeditionState.Mode.AWAY)
	var saved: Dictionary = _plan.to_dict()
	assert_array(ExpeditionState.validate_dict(saved)).is_empty()
	assert_bool(ExpeditionState.from_dict(saved).trouble.dialled).is_true()
