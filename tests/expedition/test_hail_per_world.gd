## Tests for talking to many teams (M10-03): the base hails, recalls and orders only the team on
## the Ring's world; a world with no team gets SEND TEAM on the rail; a MOTH relay reaches the
## first team away when nobody can go; Charge at maximum works while any team is missing; a
## mission order to a world with a team is refused.
## Bible: docs/content/m10-many-teams.md section 2
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const DialFixture := preload("res://tests/gate/dial_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const OTHER: StringName = &"world_extra_0"
const EMPTY: StringName = &"world_extra_1"

var _state: GameState = null
var _simulation: Simulation = null
var _first: ExpeditionState = null
var _second: ExpeditionState = null


func before_test() -> void:
	_state = Fixture.state()
	_state.galaxy.get_world(OTHER).authored_facts = ProbeFixture.mild_facts(OTHER)
	_state.worlds.statuses[OTHER] = WorldsState.WorldStatus.PROBED
	_simulation = Fixture.simulation(_state)
	_first = _send(Fixture.WORLD_ID, StartingStaff.SOLDIER)
	_second = _send(OTHER, StartingStaff.SCIENTIST)


func _open(world: StringName) -> void:
	if _state.gate.mode == GateState.RingMode.LOCKED:
		_simulation.submit(CloseWormholeCommand.new())
	var address: GateAddress = DialFixture.address_of(_state.galaxy, world)
	assert_bool(_simulation.submit(DialCommand.create(address)).is_ok).is_true()
	for attempt: int in 30:
		if _state.gate.mode == GateState.RingMode.LOCKED:
			return
		_simulation.advance_tick()


func _send(world: StringName, role: StringName) -> ExpeditionState:
	_open(world)
	var leader: PersonState = null
	for person: PersonState in ExpeditionRules.free_people(_state):
		if person.role == role and leader == null:
			leader = person
	(
		assert_bool(_simulation.submit(SendTeamCommand.create(TeamPick.create(leader.id))).is_ok)
		. is_true()
	)
	return _state.expeditions.at_world(world)


func test_hail_and_recall_reach_only_the_team_on_the_ring_world() -> void:
	assert_object(TeamContactRules.talk_target(_state)).is_same(_second)
	_simulation.advance_tick()
	var heard_first: int = _first.heard_tick
	assert_bool(_simulation.submit(HailTeamCommand.new()).is_ok).is_true()
	assert_int(_second.heard_tick).is_equal(_state.clock.tick)
	assert_int(_first.heard_tick).is_equal(heard_first)
	_state.conversations.active = null
	assert_bool(_simulation.submit(RecallTeamCommand.new()).is_ok).is_true()
	assert_bool(_second.recalled).is_true()
	assert_bool(_first.recalled).is_false()
	assert_bool(SendRailRules.team_is_hail(_state)).is_true()


func test_a_world_with_no_team_sends_and_does_not_hail() -> void:
	_open(EMPTY)
	assert_object(TeamContactRules.talk_target(_state)).is_null()
	assert_bool(TeamContactRules.can_hail_team(_state)).is_false()
	assert_str(String(RecallTeamCommand.new().validate(_state).error_code)).is_equal(
		String(RecallTeamCommand.NOT_AWAY)
	)
	assert_array(TeamContactRules.open_orders(_state)).is_empty()
	assert_bool(SendRailRules.team_is_hail(_state)).is_false()
	assert_object(SendRailRules.command_for(_state, &"team")).is_instanceof(SendTeamCommand)


func test_relay_reaches_the_first_team_away_only_when_nobody_can_go() -> void:
	_state.flags[ResearchPerks.MOTH_RELAY] = true
	_open(EMPTY)
	assert_object(TeamContactRules.talk_target(_state)).is_same(_first)
	assert_bool(SendRailRules.team_is_hail(_state)).is_false()
	for person: PersonState in ExpeditionRules.free_people(_state):
		person.injury = PersonState.Injury.LIGHT
	assert_bool(SendRailRules.team_is_hail(_state)).is_true()
	assert_object(SendRailRules.command_for(_state, &"team")).is_instanceof(HailTeamCommand)


func test_charge_at_maximum_while_any_team_is_missing() -> void:
	var refused: CommandResult = ChargeAtMaximumCommand.new().validate(_state)
	assert_str(String(refused.error_code)).is_equal(String(ChargeAtMaximumCommand.NO_RESCUE))
	_second.mode = ExpeditionState.Mode.MISSING
	assert_bool(ChargeAtMaximumCommand.new().validate(_state).is_ok).is_true()


func test_mission_order_to_a_world_with_a_team_is_refused() -> void:
	_simulation.submit(CloseWormholeCommand.new())
	var address: GateAddress = DialFixture.address_of(_state.galaxy, OTHER)
	var pick: TeamPick = TeamPick.create(ExpeditionRules.free_people(_state)[0].id)
	var order: OrderMissionCommand = OrderMissionCommand.create(address, OTHER, pick)
	assert_str(String(order.validate(_state).error_code)).is_equal(
		String(ExpeditionRules.TEAM_THERE)
	)
	var elsewhere: GateAddress = DialFixture.address_of(_state.galaxy, EMPTY)
	assert_bool(OrderMissionCommand.create(elsewhere, EMPTY, pick).validate(_state).is_ok).is_true()
