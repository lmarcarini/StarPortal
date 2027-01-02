## Tests for trouble during the day (FieldTrouble, owner 2026-12-28): the day's event comes at a
## hidden hour, or under the base's eyes while the portal is open to the team; then the leader calls
## before anyone is hurt and the answer decides, a cut-off team can still be saved by a portal
## opened in time, and with the portal closed setbacks land as before.
## Bible: docs/content/m3-beyond-the-ring.md section 4 (Trouble during the day)
extends GdUnitTestSuite

## Answers of the call, by place.
enum Answer { WAIT_OUT, LEAVE_IT, COME_HOME, TAKE_RISK }

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const RescueFixture := preload("res://tests/expedition/rescue_fixture.gd")
const DAY: int = TimeMath.TICKS_PER_DAY
const LIGHT: FieldEventDef.Setback = FieldEventDef.Setback.LIGHT
const MISSED: FieldEventDef.Setback = FieldEventDef.Setback.MISSED

var _state: GameState
var _plan: ExpeditionState
var _simulation: Simulation
var _setback: FieldEventDef.Setback = LIGHT
var _draws: int = 0


func before_test() -> void:
	_state = Fixture.state()
	_state.flags[ResearchPerks.RING_RADIO] = true
	for id: StringName in [
		TeamContactRules.HAIL_CONVERSATION,
		FieldTrouble.CONVERSATION,
		FieldTrouble.RING_CONVERSATION
	]:
		_state.conversation_defs[id] = load("res://data/conversations/%s.tres" % id)
	_draws = 0
	_setback = LIGHT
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
	var event: StringName = &"loose_scree" if _setback == LIGHT else &"watchers"
	var leader: PersonState = state.staff.find_person(plan.leader_id)
	var trouble: HeldTrouble = HeldTrouble.create(event, _setback, leader)
	if FieldTrouble.is_held(state, plan, _setback):
		FieldTrouble.hold(state, plan, trouble)
		return ""
	return ExpeditionFieldDay.land(state, trouble)


func _send(closes: bool) -> void:
	RescueFixture.send(_simulation)
	_plan = _state.expedition
	if closes:
		_simulation.submit(CloseWormholeCommand.new())


func _hurt() -> int:
	return TeamHealth.hurt(_state, _plan).size()


func _is_called() -> bool:
	var active: ActiveConversation = _state.conversations.active
	return active != null and active.conversation == FieldTrouble.CONVERSATION


func _answer(index: int) -> void:
	for guard: int in 20:
		var active: ActiveConversation = _state.conversations.active
		if active == null:
			return
		var next: Command = AdvanceConversationCommand.new()
		if active.phase == ActiveConversation.Phase.CHOICE:
			next = ChooseOptionCommand.new(index)
		assert_bool(_simulation.submit(next).is_ok).is_true()


func test_with_the_portal_closed_it_strikes_at_a_hidden_hour() -> void:
	_state.flags.erase(ResearchPerks.RING_RADIO)
	_send(true)
	var strikes: int = FieldTrouble.strikes_at(_plan)
	assert_int(strikes - _plan.departed_tick).is_between(6 * 60, 18 * 60 - 1)
	Fixture.advance(_simulation, strikes - _state.clock.tick - 1)
	assert_int(_draws).is_equal(0)
	Fixture.advance(_simulation, 2)
	assert_int(_draws).is_equal(1)
	assert_int(_hurt()).is_equal(1)
	assert_bool(_is_called()).is_false()
	assert_array(_plan.day_results).is_empty()
	Fixture.advance(_simulation, _plan.next_day_end_tick() - _state.clock.tick + 1)
	assert_array(_plan.day_results).is_equal([ExpeditionState.DAY_OK])


func test_an_open_portal_brings_the_call_before_anyone_is_hurt() -> void:
	_send(false)
	Fixture.advance(_simulation, FieldTrouble.WATCH_TICKS - 2)
	assert_bool(_is_called()).is_false()
	Fixture.advance(_simulation, 4)
	assert_bool(_is_called()).is_true()
	assert_int(_hurt()).is_equal(0)
	assert_str(_state.conversations.active.voice).ends_with("/loose_scree")


func test_without_the_radio_nobody_calls() -> void:
	_state.flags.erase(ResearchPerks.RING_RADIO)
	_send(false)
	Fixture.advance(_simulation, FieldTrouble.WATCH_TICKS + 5)
	assert_int(_draws).is_equal(0)


func test_waiting_it_out_costs_a_day_and_the_event_is_drawn_again() -> void:
	_send(false)
	Fixture.advance(_simulation, FieldTrouble.WATCH_TICKS + 2)
	var due: int = TeamContactRules.due_tick_of(_plan)
	_answer(Answer.WAIT_OUT)
	assert_object(_plan.trouble).is_null()
	assert_int(TeamContactRules.due_tick_of(_plan)).is_equal(due + DAY)
	Fixture.advance(_simulation, 10)
	assert_int(_draws).is_equal(1)
	_simulation.submit(CloseWormholeCommand.new())
	Fixture.advance(_simulation, _plan.next_day_end_tick() - _state.clock.tick + 1)
	assert_int(_draws).is_equal(2)
	assert_int(_hurt()).is_equal(0)
	assert_array(_plan.day_results).is_equal([ExpeditionState.DAY_OK])


func test_leaving_it_wastes_the_day_and_hurts_nobody() -> void:
	_send(false)
	Fixture.advance(_simulation, FieldTrouble.WATCH_TICKS + 2)
	_answer(Answer.LEAVE_IT)
	assert_str(_plan.today).is_equal(ExpeditionState.DAY_WASTED)
	assert_int(_hurt()).is_equal(0)


func _take_risk(chance: int) -> Array[StringName]:
	var notices: Array[StringName] = []
	_simulation.event_posted.connect(
		func(event: StringName, args: Array) -> void:
			if event == &"notice_posted":
				notices.append(args[0])
	)
	_send(false)
	Fixture.advance(_simulation, FieldTrouble.WATCH_TICKS + 2)
	_plan.trouble.chance = chance
	_answer(Answer.TAKE_RISK)
	assert_bool(_plan.trouble.risked).is_true()
	Fixture.advance(_simulation, 1)
	assert_object(_plan.trouble).is_null()
	return notices


func test_a_risk_that_works_saves_the_day() -> void:
	assert_array(_take_risk(100)).contains([&"risk_finding"])
	assert_str(_plan.today).is_equal(ExpeditionState.DAY_OK)
	assert_int(_hurt()).is_equal(0)


func test_a_risk_that_fails_lands_the_setback() -> void:
	assert_array(_take_risk(0)).contains([&"risk_light"])
	assert_int(_hurt()).is_equal(1)


func test_a_risk_that_fails_can_cut_the_team_off() -> void:
	_setback = MISSED
	assert_array(_take_risk(0)).contains([&"risk_missed"])
	assert_str(_plan.today).is_equal(ExpeditionState.DAY_MISSED)


func test_a_risk_taken_is_saved() -> void:
	var trouble: HeldTrouble = HeldTrouble.create(&"loose_scree", LIGHT, null)
	trouble.risked = true
	assert_array(HeldTrouble.errors(trouble.to_dict())).is_empty()
	assert_bool(HeldTrouble.from_value(trouble.to_dict()).risked).is_true()


func test_every_outcome_of_a_risk_has_words() -> void:
	var outcomes: Array[String] = [ExpeditionFieldDay.FINDING, CriticalRules.OUTCOME]
	outcomes.append_array(FieldEventDef.SETBACK_NAMES)
	for outcome: String in outcomes:
		var key: StringName = EventToasts.key_of(StringName(FieldTrouble.RISK_NOTICE + outcome))
		assert_str(tr(key)).is_not_equal(String(key))


func test_coming_home_walks_the_team_through_unhurt() -> void:
	_send(false)
	Fixture.advance(_simulation, FieldTrouble.WATCH_TICKS + 2)
	var people: Array[StringName] = _plan.member_ids()
	_answer(Answer.COME_HOME)
	Fixture.advance(_simulation, 2)
	assert_bool(_state.expedition.is_out()).is_false()
	for person_id: StringName in people:
		assert_bool(_state.staff.find_person(person_id).is_injured()).is_false()


func test_a_call_with_no_order_leaves_the_team_to_its_luck() -> void:
	_send(false)
	Fixture.advance(_simulation, FieldTrouble.WATCH_TICKS + 2)
	ConversationRules.end_link(_state, true)
	_simulation.submit(AdvanceConversationCommand.new())
	Fixture.advance(_simulation, 1)
	assert_int(_hurt()).is_equal(1)
	assert_bool(_is_called()).is_false()


func test_a_cut_off_team_is_saved_by_a_portal_opened_in_time() -> void:
	_setback = MISSED
	_send(true)
	Fixture.advance(_simulation, FieldTrouble.strikes_at(_plan) - _state.clock.tick + 1)
	assert_object(_plan.trouble).is_not_null()
	assert_int(_plan.mode).is_equal(ExpeditionState.Mode.AWAY)
	# Nobody answered when it dialled home.
	_simulation.submit(IgnoreIncomingCommand.new())
	ProbeFixture.open(_simulation)
	Fixture.advance(_simulation, 1)
	assert_bool(_is_called()).is_true()
	_answer(Answer.LEAVE_IT)
	assert_str(_plan.today).is_equal(ExpeditionState.DAY_WASTED)


func test_a_cut_off_team_nobody_reached_misses_its_check_in() -> void:
	_setback = MISSED
	_send(true)
	Fixture.advance(_simulation, _plan.next_day_end_tick() - _state.clock.tick + 1)
	assert_int(_plan.mode).is_equal(ExpeditionState.Mode.MISSING)
	assert_object(_plan.trouble).is_null()


func test_the_running_day_is_saved() -> void:
	_setback = MISSED
	_send(true)
	Fixture.advance(_simulation, FieldTrouble.strikes_at(_plan) - _state.clock.tick + 1)
	var saved: Dictionary = _plan.to_dict()
	assert_array(ExpeditionState.validate_dict(saved)).is_empty()
	var loaded: ExpeditionState = ExpeditionState.from_dict(saved)
	assert_dict(loaded.to_dict()).is_equal(saved)
	assert_str(String(loaded.trouble.event_id)).is_equal("watchers")
	saved["today"] = "ok"
	assert_array(ExpeditionState.validate_dict(saved)).is_not_empty()
	saved.erase("trouble")
	assert_array(ExpeditionState.validate_dict(saved)).is_empty()
	saved["today"] = "great"
	assert_array(ExpeditionState.validate_dict(saved)).is_not_empty()
