## Tests for one team per address and the Ring queue (M10-02): two teams on two worlds, a team
## refused only on a world that has one, people out not free, every team's days run, teams due
## while the Ring is linked wait (and say so) and come home one at a time, teams in trouble call
## first, and a lost team does not close another team's call.
## Bible: docs/content/m10-many-teams.md sections 1 and 2
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const DialFixture := preload("res://tests/gate/dial_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const OTHER: StringName = &"world_extra_0"
const DAY: int = TimeMath.TICKS_PER_DAY

var _state: GameState = null
var _simulation: Simulation = null
var _missed_world: StringName = &""


func before_test() -> void:
	_state = Fixture.state()
	_state.galaxy.get_world(OTHER).authored_facts = ProbeFixture.mild_facts(OTHER)
	_state.worlds.statuses[OTHER] = WorldsState.WorldStatus.PROBED
	_simulation = Fixture.simulation(_state)
	_missed_world = &""
	for system: SimSystem in _simulation._systems:
		if system is ExpeditionSystem:
			(system as ExpeditionSystem).resolve_day = _resolve_day


func _resolve_day(state: GameState, _day: int, _rng: RandomNumberGenerator) -> String:
	var missed: bool = state.expedition.world_id == _missed_world
	return ExpeditionState.DAY_MISSED if missed else ExpeditionState.DAY_OK


func _open(world: StringName) -> void:
	if _state.gate.mode != GateState.RingMode.IDLE or _state.gate.has_incoming():
		_close()
	var address: GateAddress = DialFixture.address_of(_state.galaxy, world)
	assert_bool(_simulation.submit(DialCommand.create(address)).is_ok).is_true()
	for attempt: int in 30:
		if _state.gate.mode == GateState.RingMode.LOCKED:
			return
		_simulation.advance_tick()
	assert_bool(false).override_failure_message("%s did not lock" % world).is_true()


func _close() -> void:
	if _state.gate.has_incoming() and not _state.gate.is_incoming_lock():
		_state.gate.clear_incoming()
		return
	if _state.gate.mode == GateState.RingMode.LOCKED:
		_simulation.submit(CloseWormholeCommand.new())


## A one-person team led by the first free person of [param role].
func _pick(role: StringName) -> TeamPick:
	for person: PersonState in ExpeditionRules.free_people(_state):
		if person.role == role:
			return TeamPick.create(person.id)
	return null


func _send(world: StringName, role: StringName) -> ExpeditionState:
	_open(world)
	var sent: CommandResult = _simulation.submit(SendTeamCommand.create(_pick(role)))
	assert_bool(sent.is_ok).override_failure_message(str(sent.error_code)).is_true()
	return _state.expeditions.at_world(world)


func _advance(ticks: int) -> void:
	for index: int in ticks:
		_simulation.advance_tick()


func test_two_teams_on_two_worlds() -> void:
	var first: ExpeditionState = _send(Fixture.WORLD_ID, StartingStaff.SOLDIER)
	var second: ExpeditionState = _send(OTHER, StartingStaff.ENGINEER)
	assert_array(_state.expeditions.teams()).has_size(2)
	assert_int(first.number).is_equal(1)
	assert_int(second.number).is_equal(2)
	var refused: CommandResult = SendTeamCommand.create(_pick(StartingStaff.SCIENTIST)).validate(
		_state
	)
	assert_str(String(refused.error_code)).is_equal(String(ExpeditionRules.TEAM_THERE))
	var busy: StringName = first.leader_id
	assert_str(String(ExpeditionRules.person_error(_state, busy))).is_equal(
		String(StaffRules.ON_EXPEDITION)
	)
	assert_bool(busy in ExpeditionRules.free_people(_state).map(_id)).is_false()


func _id(person: PersonState) -> StringName:
	return person.id


func test_teams_wait_while_the_ring_is_linked_then_come_home_one_at_a_time() -> void:
	var first: ExpeditionState = _send(Fixture.WORLD_ID, StartingStaff.SOLDIER)
	var second: ExpeditionState = _send(OTHER, StartingStaff.SOLDIER)
	_advance(first.next_day_end_tick() - _state.clock.tick - 40)
	_open(&"world_extra_1")
	_advance(second.next_day_end_tick() - _state.clock.tick + 2)
	assert_int(_state.gate.mode).is_equal(GateState.RingMode.LOCKED)
	assert_bool(TeamContactRules.is_waiting(_state, first)).is_true()
	assert_bool(TeamContactRules.is_waiting(_state, second)).is_true()
	var waiting: Array = AlertRules.current(_state).filter(
		func(entry: AlertEntry) -> bool: return entry.kind == &"team_waiting"
	)
	assert_int(waiting.size()).is_equal(2)
	assert_bool(first.is_out() and second.is_out()).is_true()
	_close()
	_simulation.advance_tick()
	assert_bool(first.is_out()).override_failure_message("T-1 is due first").is_false()
	assert_bool(_state.expeditions.at_world(OTHER) != null).is_true()
	assert_str(String(_state.gate.connected_world_id)).is_equal(String(Fixture.WORLD_ID))
	_advance(TeamContactRules.RETURN_TICKS + 2)
	assert_array(_state.expeditions.teams()).is_empty()
	assert_str(String(_state.gate.connected_world_id)).is_equal(String(OTHER))


func test_queue_puts_teams_in_trouble_first_then_the_earliest_due() -> void:
	var first: ExpeditionState = _send(Fixture.WORLD_ID, StartingStaff.SOLDIER)
	var second: ExpeditionState = _send(OTHER, StartingStaff.SCIENTIST)
	assert_array(_state.expeditions.queue()).is_equal([first, second])
	second.mode = ExpeditionState.Mode.MISSING
	second.missed_tick = _state.clock.tick
	second.day_results.append(ExpeditionState.DAY_MISSED)
	assert_array(_state.expeditions.queue()).is_equal([second, first])


func test_the_first_team_in_trouble_calls_and_its_world_answers() -> void:
	_send(Fixture.WORLD_ID, StartingStaff.SCIENTIST)
	var second: ExpeditionState = _send(OTHER, StartingStaff.SCIENTIST)
	_missed_world = OTHER
	_close()
	_advance(second.next_day_end_tick() - _state.clock.tick + 2)
	assert_int(second.mode).is_equal(ExpeditionState.Mode.MISSING)
	assert_bool(_state.gate.has_incoming()).is_true()
	assert_int(_state.expeditions.caller_number).is_equal(second.number)
	TeamContactRules.answer_call(_state)
	assert_str(String(_state.gate.connected_world_id)).is_equal(String(OTHER))
	assert_object(_state.expedition).is_same(second)
	assert_int(_state.expeditions.caller_number).is_equal(0)


func test_a_team_lost_elsewhere_leaves_another_teams_call_open() -> void:
	var first: ExpeditionState = _send(Fixture.WORLD_ID, StartingStaff.SCIENTIST)
	var second: ExpeditionState = _send(OTHER, StartingStaff.ENGINEER)
	_close()
	_state.gate.incoming_faction = TeamContactRules.TEAM_CALLER
	RingControl.answer_incoming(_state.gate, OTHER, _state.clock.tick)
	_state.expeditions.acting = first
	ExpeditionRescue.lose_team(_state, ExpeditionRescue.LOST_WINDOW)
	_state.expeditions.acting = null
	assert_bool(first.is_out()).is_false()
	assert_int(_state.gate.mode).is_equal(GateState.RingMode.LOCKED)
	assert_bool(second.is_out()).is_true()
