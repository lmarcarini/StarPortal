## Tests for a team that dials home (owner, 2026-12-30): staged, its call waits for the portal view
## and settles by itself when nobody does; a closed Shutter keeps it out, makes its injured worse
## and it calls again 6 hours later, also after a save; the base's own wormhole lets it in at once;
## a team in trouble that is shut out calls again too.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Incoming calls)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const RescueFixture := preload("res://tests/expedition/rescue_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const DAY: int = TimeMath.TICKS_PER_DAY

var _state: GameState
var _events: Array[StringName] = []


func before_test() -> void:
	_state = Fixture.state()
	_events.clear()


## A simulation with a team sent out on two days and the wormhole closed behind it.
func _send(missed_day: int = -1) -> Simulation:
	var simulation: Simulation = RescueFixture.simulation(_state, missed_day)
	simulation.event_posted.connect(
		func(name: StringName, _args: Array) -> void: _events.append(name)
	)
	RescueFixture.send(simulation)
	simulation.submit(CloseWormholeCommand.new())
	return simulation


func _until_call(simulation: Simulation) -> void:
	for index: int in 2 * DAY + 2:
		if _state.gate.has_incoming():
			return
		simulation.advance_tick()


func test_a_staged_call_waits_for_the_eighth_seal() -> void:
	var simulation: Simulation = _send()
	_state.gate.staged_calls = true
	_until_call(simulation)
	assert_bool(IncomingCalls.is_ours(_state)).is_true()
	assert_str(String(IncomingCalls.origin(_state))).is_equal(String(Fixture.WORLD_ID))
	assert_bool(_state.expedition.is_out()).is_true()
	assert_array(_events).contains([&"incoming_wormhole"])
	assert_bool(simulation.submit(ResolveIncomingCommand.new()).is_ok).is_true()
	assert_bool(_state.expeditions.any_out()).is_false()
	assert_bool(TeamContactRules.is_team_call(_state)).is_true()
	assert_array(_events).contains([&"incoming_ended", &"team_returned", &"team_debrief"])


func test_a_staged_call_nobody_settles_lets_them_in() -> void:
	var simulation: Simulation = _send()
	_state.gate.staged_calls = true
	_until_call(simulation)
	Fixture.advance(simulation, IncomingCalls.STAGED_TICKS + 2)
	assert_bool(_state.expeditions.any_out()).is_false()


func test_shut_out_they_get_worse_and_call_again() -> void:
	var simulation: Simulation = _send()
	var plan: ExpeditionState = _state.expedition
	var ids: Array[StringName] = plan.member_ids()
	var light: PersonState = _state.staff.find_person(ids[0])
	var serious: PersonState = _state.staff.find_person(ids[1])
	InjuryRules.injure(light, PersonState.Injury.LIGHT)
	InjuryRules.injure(serious, PersonState.Injury.SERIOUS)
	_state.gate.shutter = GateState.Shutter.CLOSED
	Fixture.advance(simulation, 2 * DAY + 1)
	assert_array(_events).contains([&"team_shut_out"])
	assert_int(plan.shut_out).is_equal(1)
	assert_int(light.injury).is_equal(PersonState.Injury.SERIOUS)
	assert_int(serious.injury).is_equal(PersonState.Injury.CRITICAL)
	assert_int(_state.gate.mode).is_equal(GateState.RingMode.IDLE)
	var data: Dictionary = JSON.parse_string(JSON.stringify(_state.to_dict()))
	assert_array(GameState.validate_dict(data)).is_empty()
	assert_int(GameState.from_dict(data).expedition.call_tick).is_equal(plan.call_tick)
	_state.gate.shutter = GateState.Shutter.OPEN
	Fixture.advance(simulation, TeamReturn.RETRY_TICKS - 2)
	assert_bool(_state.expeditions.any_out()).is_true()
	Fixture.advance(simulation, 3)
	assert_bool(_state.expeditions.any_out()).is_false()
	assert_int(_state.expedition.shut_out).is_equal(0)


func test_the_bases_own_wormhole_lets_them_in() -> void:
	var simulation: Simulation = _send()
	_state.gate.shutter = GateState.Shutter.CLOSED
	Fixture.advance(simulation, 2 * DAY + 1)
	_state.gate.shutter = GateState.Shutter.OPEN
	ProbeFixture.open(simulation)
	Fixture.advance(simulation, 2)
	assert_bool(_state.expeditions.any_out()).is_false()


func test_a_team_in_trouble_calls_again() -> void:
	var simulation: Simulation = _send(0)
	_state.gate.shutter = GateState.Shutter.CLOSED
	Fixture.advance(simulation, DAY + 3)
	assert_bool(_state.gate.has_incoming()).is_true()
	assert_bool(simulation.submit(ResolveIncomingCommand.new()).is_ok).is_true()
	assert_bool(_state.gate.has_incoming()).is_false()
	_state.gate.shutter = GateState.Shutter.OPEN
	Fixture.advance(simulation, TeamReturn.RETRY_TICKS + 2)
	assert_bool(_state.gate.has_incoming()).is_true()
	assert_bool(simulation.submit(ResolveIncomingCommand.new()).is_ok).is_true()
	assert_bool(TeamContactRules.is_team_call(_state)).is_true()
