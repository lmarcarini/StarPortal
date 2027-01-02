## Tests for sending a team (M9-02: SendTeamCommand, TeamPick, ExpeditionRules, PurposeRules):
## a team of 1 to 4 people of any roles goes straight through an open outgoing wormhole with no
## plan; only a leader is required; the leader's role sets the purpose; the send needs no team
## out, an outgoing wormhole (not an answered incoming one) and 10 minutes left on its time
## limit and on its charge, and gives a clear reason otherwise.
## Bible: docs/content/m9-expeditions-first.md sections 2, 3 and 4
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")

var _state: GameState
var _simulation: Simulation


func before_test() -> void:
	_state = Fixture.state()
	_simulation = Fixture.simulation(_state)


func _error(command: Command) -> String:
	return String(command.validate(_state).error_code)


func _pick_of(role: StringName, extra: int = 0) -> TeamPick:
	var pick: TeamPick = Fixture.team(_state, role)
	pick.member_ids = pick.member_ids.slice(0, extra)
	return pick


func test_locked_before_the_unlock() -> void:
	ProbeFixture.open(_simulation)
	_state.flags.erase(ExpeditionUnlock.FLAG)
	assert_str(_error(Fixture.survey(_state))).is_equal("expeditions_locked")


func test_teams_of_one_to_four_of_any_roles_go_with_no_plan() -> void:
	for size: int in [1, 2, 3, 4]:
		before_test()
		ProbeFixture.open(_simulation)
		var pick: TeamPick = _pick_of(StartingStaff.ANALYST, size - 1)
		assert_int(pick.ids().size()).is_equal(size)
		assert_bool(_simulation.submit(SendTeamCommand.create(pick)).is_ok).is_true()
		var trip: ExpeditionState = _state.expedition
		assert_int(trip.mode).is_equal(ExpeditionState.Mode.AWAY)
		assert_array(trip.member_ids()).is_equal(pick.ids())
		assert_str(String(trip.leader_id)).is_equal(String(pick.leader_id))
		assert_str(String(trip.world_id)).is_equal(String(Fixture.WORLD_ID))


func test_the_leader_sets_the_purpose() -> void:
	var expected: Dictionary[StringName, ExpeditionState.Purpose] = {
		StartingStaff.SOLDIER: ExpeditionState.Purpose.SURVEY,
		StartingStaff.SCIENTIST: ExpeditionState.Purpose.SCIENTIFIC,
		StartingStaff.ENGINEER: ExpeditionState.Purpose.SALVAGE,
		StartingStaff.ANALYST: ExpeditionState.Purpose.ARCHAEOLOGICAL,
		StartingStaff.MEDIC: ExpeditionState.Purpose.CONTACT,
	}
	for role: StringName in expected:
		assert_int(PurposeRules.of_role(role)).is_equal(expected[role])
	ProbeFixture.open(_simulation)
	assert_bool(
		_simulation.submit(SendTeamCommand.create(_pick_of(StartingStaff.SOLDIER, 1))).is_ok
	)
	assert_int(_state.expedition.purpose).is_equal(ExpeditionState.Purpose.SURVEY)
	assert_int(_state.expedition.days()).is_equal(1)


func test_same_team_with_another_leader_has_another_purpose() -> void:
	var pick: TeamPick = Fixture.team(_state, StartingStaff.SCIENTIST)
	var engineer: StringName = pick.member_ids[0]
	assert_int(PurposeRules.of_pick(_state, pick)).is_equal(ExpeditionState.Purpose.SCIENTIFIC)
	var others: Array[StringName] = [pick.leader_id]
	others.append_array(pick.member_ids.slice(1))
	var swapped: TeamPick = TeamPick.create(engineer, others)
	assert_int(PurposeRules.of_pick(_state, swapped)).is_equal(ExpeditionState.Purpose.SALVAGE)


func test_team_rules() -> void:
	ProbeFixture.open(_simulation)
	var pick: TeamPick = Fixture.team(_state)
	var none: TeamPick = TeamPick.create(&"", pick.member_ids)
	assert_str(_error(SendTeamCommand.create(none))).is_equal("no_leader")
	var twice: TeamPick = TeamPick.create(pick.leader_id, [pick.leader_id])
	assert_str(_error(SendTeamCommand.create(twice))).is_equal("duplicate_member")
	var five: TeamPick = pick.duplicate()
	five.member_ids.append(Fixture.person_of(_state, StartingStaff.ANALYST).id)
	assert_str(_error(SendTeamCommand.create(five))).is_equal("team_too_large")
	var stranger: TeamPick = TeamPick.create(&"nobody")
	assert_str(_error(SendTeamCommand.create(stranger))).is_equal("unknown_person")


func test_expedition_training_allows_five() -> void:
	ProbeFixture.open(_simulation)
	var five: TeamPick = Fixture.team(_state)
	five.member_ids.append(Fixture.person_of(_state, StartingStaff.ANALYST).id)
	assert_str(_error(SendTeamCommand.create(five))).is_equal("team_too_large")
	_state.flags[OfficePerks.TEAMS_OF_FIVE] = true
	assert_str(_error(SendTeamCommand.create(five))).is_empty()


func test_injured_member_refused() -> void:
	ProbeFixture.open(_simulation)
	var command: SendTeamCommand = Fixture.survey(_state)
	var member: StringName = command.pick.member_ids[1]
	InjuryRules.injure(_state.staff.find_person(member), PersonState.Injury.LIGHT)
	assert_str(_error(command)).is_equal("member_injured")


func test_salvage_target_must_be_recoverable_or_empty() -> void:
	ProbeFixture.open(_simulation)
	_state.worlds.targets.by_world.clear()
	assert_str(_error(Fixture.recover(_state))).is_equal("target_not_recoverable")
	var search: SendTeamCommand = SendTeamCommand.create(
		Fixture.team(_state, StartingStaff.ENGINEER)
	)
	assert_str(_error(search)).is_empty()
	WorldProgress.raise_target(
		_state, Fixture.WORLD_ID, Fixture.ANCHOR_ID, TargetStates.State.RECOVERABLE
	)
	assert_str(_error(Fixture.recover(_state))).is_empty()


func test_send_needs_an_open_outgoing_wormhole() -> void:
	assert_str(_error(Fixture.survey(_state))).is_equal("no_wormhole")
	_state.gate.incoming_faction = TeamContactRules.TEAM_CALLER
	_state.gate.incoming_until_tick = _state.clock.tick + 60
	RingControl.answer_incoming(_state.gate, Fixture.WORLD_ID, _state.clock.tick)
	assert_str(_error(Fixture.survey(_state))).is_equal("incoming_lock")
	RingControl.close(_state.gate)
	_state.gate.clear_incoming()
	ProbeFixture.open(_simulation)
	assert_str(_error(Fixture.survey(_state))).is_empty()


func test_send_refused_with_a_team_out_or_missing() -> void:
	ProbeFixture.open(_simulation)
	assert_bool(_simulation.submit(Fixture.survey(_state)).is_ok).is_true()
	var other: TeamPick = TeamPick.create(Fixture.person_of(_state, StartingStaff.ANALYST).id)
	assert_str(_error(SendTeamCommand.create(other))).is_equal("team_there")
	_state.expedition.mode = ExpeditionState.Mode.MISSING
	assert_str(_error(SendTeamCommand.create(other))).is_equal("team_there")


func test_command_round_trips() -> void:
	var command: SendTeamCommand = Fixture.recover(_state)
	var data: Dictionary = JSON.parse_string(JSON.stringify(command.to_dict()))
	var rebuilt: Result = CommandFactory.from_dict(data)
	assert_bool(rebuilt.is_ok).is_true()
	var again: SendTeamCommand = rebuilt.value
	assert_dict(again.to_dict()).is_equal(command.to_dict())
	assert_bool(CommandFactory.from_dict({"type": "send_team"}).is_ok).is_false()


func test_send_refused_near_the_time_limit() -> void:
	ProbeFixture.open(_simulation)
	var limit: int = GateQueries.max_open_ticks(_state)
	_state.gate.lock_started_tick = _state.clock.tick - (limit - 10)
	assert_str(_error(Fixture.survey(_state))).is_empty()
	_state.gate.lock_started_tick -= 1
	var result: CommandResult = Fixture.survey(_state).validate(_state)
	assert_str(String(result.error_code)).is_equal("not_enough_open_time")
	assert_str(result.detail).is_equal("EXPEDITION_NOT_ENOUGH_TIME")


func test_send_refused_on_low_charge() -> void:
	ProbeFixture.open(_simulation)
	for bank_id: StringName in _state.power.charge_rates:
		_state.power.charge_rates[bank_id] = 0
	var net: float = PowerRules.charge_mw(_state) - PowerMath.drain_mw(_state.gate, _state.balance)
	assert_float(net).is_less(0.0)
	_state.power.stored_mwh = -net / 60.0 * 10.0 + 0.001
	assert_int(ExpeditionRules.open_ticks_left(_state)).is_equal(10)
	assert_str(_error(Fixture.survey(_state))).is_empty()
	_state.power.stored_mwh = -net / 60.0 * 9.5
	assert_str(_error(Fixture.survey(_state))).is_equal("not_enough_open_time")


## Owner, 2026-12-27: they can go, and they leave their post for good.
func test_someone_who_works_in_a_room_leaves_the_post_to_go() -> void:
	ProbeFixture.open(_simulation)
	var pick: TeamPick = _pick_of(StartingStaff.SCIENTIST, 1)
	var room: RoomState = WalkRules.first_room(_state, &"room_control")
	var worker: PersonState = _state.staff.find_person(pick.member_ids[0])
	worker.room_id = room.id
	assert_bool(ExpeditionRules.free_people(_state).has(worker)).is_false()
	assert_bool(ExpeditionRules.people_at_posts(_state).has(worker)).is_true()
	assert_array(ExpeditionRules.people_at_posts(_state, [pick.leader_id])).is_empty()
	assert_bool(MusterCommand.create(worker.id).validate(_state).is_ok).is_true()
	assert_str(String(worker.room_id)).is_equal(String(room.id))
	assert_bool(_simulation.submit(SendTeamCommand.create(pick)).is_ok).is_true()
	assert_bool(worker.is_assigned()).is_false()
	assert_bool(ExpeditionRules.people_at_posts(_state).has(worker)).is_false()
	assert_bool(StaffRules.unassigned_of_role(_state, worker.role).has(worker)).is_false()
