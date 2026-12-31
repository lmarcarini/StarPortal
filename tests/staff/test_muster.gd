## Teams muster at the Gate Room and walk home (M16-07): nobody is in the Gate Room before they
## have walked there, GO sends the team at once (locked in, the portal view) while a team marked
## to leave by an older save still waits for the last arrival, the mustering saves, a mission
## order from a closed gate dials only once the team has gathered, shifts never move a called
## person, and a team back from the Ring starts in the Gate Room and walks home.
## Bible: docs/content/base-3d.md section 8
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const DialFixture := preload("res://tests/gate/dial_fixture.gd")

var _game: GameState
var _sim: Simulation


func before_test() -> void:
	_game = Fixture.state()
	RoomDoors.assign_placed(_game.base, _game.room_defs, _game.base.rooms)
	var expedition := ExpeditionSystem.new()
	expedition.resolve_day = func(_s: GameState, _d: int, _r: RandomNumberGenerator) -> String:
		return ExpeditionState.DAY_OK
	var systems: Array[SimSystem] = [
		PowerSystem.new(_game.balance),
		GateSystem.new(),
		MissionOrderSystem.new(),
		ProbeSystem.new(),
		expedition,
		StaffCareSystem.new(),
		WalkSystem.new(),
	]
	_sim = Simulation.new(_game, systems)
	_game.clock.tick = 12 * 60
	Fixture.advance(_sim, 1)


func _gate() -> RoomState:
	return MusterRules.gate_room(_game)


func _in_gate(person: PersonState) -> bool:
	return MusterRules.in_gate_room(_game, person)


# A team of four, placed away from the Gate Room.
func _pick() -> TeamPick:
	return Fixture.team(_game)


func test_nobody_is_in_the_gate_room_before_walking_there() -> void:
	var pick: TeamPick = _pick()
	var far: PersonState = null
	for person_id: StringName in pick.ids():
		var person: PersonState = _game.staff.find_person(person_id)
		if not _in_gate(person):
			far = person
	assert_object(far).is_not_null()
	var result: CommandResult = _sim.submit(MusterCommand.create(far.id))
	assert_str(result.error_code).is_empty()
	assert_int(far.purpose).is_equal(PersonState.Purpose.MUSTER)
	assert_bool(_in_gate(far)).is_false()
	Fixture.advance(_sim, 60)
	assert_bool(_in_gate(far)).is_true()
	assert_int(far.walk_state).is_equal(PersonState.WalkState.AT_ROOM)


func test_a_called_person_stays_through_the_night_and_is_sent_back_by_release() -> void:
	var far: PersonState = _game.staff.people[0]
	_sim.submit(MusterCommand.create(far.id))
	Fixture.advance(_sim, 60)
	_game.clock.tick = 2 * 1440 + 23 * 60
	Fixture.advance(_sim, 200)
	assert_bool(_in_gate(far)).is_true()
	_sim.submit(ReleaseCommand.create(far.id))
	assert_int(far.purpose).is_not_equal(PersonState.Purpose.MUSTER)
	Fixture.advance(_sim, 80)
	assert_bool(_in_gate(far) and far.is_assigned()).is_false()


func test_go_sends_the_team_at_once_before_it_has_gathered() -> void:
	_game.gate.mode = GateState.RingMode.IDLE
	_open_wormhole()
	var pick: TeamPick = _pick()
	assert_bool(MusterRules.gathered(_game, pick.ids())).is_false()
	var result: CommandResult = _sim.submit(SendTeamCommand.create(pick))
	assert_bool(result.is_ok).is_true()
	Fixture.advance(_sim, 1)
	assert_bool(_game.expeditions.any_out()).is_true()
	assert_bool(_game.expeditions.mustering.is_active()).is_false()
	assert_int(_game.expedition.member_ids().size()).is_equal(pick.ids().size())
	for person_id: StringName in pick.ids():
		var person: PersonState = _game.staff.find_person(person_id)
		assert_int(person.walk_state).is_equal(PersonState.WalkState.AWAY)


func test_a_team_marked_to_leave_by_an_older_save_leaves_when_gathered() -> void:
	_game.gate.mode = GateState.RingMode.IDLE
	_open_wormhole()
	var pick: TeamPick = _pick()
	MusterRules.call_team(_game, pick.ids())
	_game.expeditions.mustering.start(pick, _game.gate.connected_world_id, _game.clock.tick)
	for tick: int in 120:
		Fixture.advance(_sim, 1)
		if _game.expeditions.any_out():
			break
		assert_bool(_game.expeditions.mustering.is_active()).is_true()
	assert_bool(_game.expeditions.any_out()).is_true()
	assert_bool(_game.expeditions.mustering.is_active()).is_false()


func test_the_mustering_saves_and_restores() -> void:
	var pick: TeamPick = _pick()
	_game.expeditions.mustering.start(pick, Fixture.WORLD_ID, 5)
	var data: Dictionary = _game.expeditions.to_dict()
	assert_array(ExpeditionsState.validate_dict(data)).is_empty()
	var back: ExpeditionsState = ExpeditionsState.from_dict(data)
	assert_bool(back.mustering.is_active()).is_true()
	assert_int(back.mustering.since_tick).is_equal(5)
	assert_array(back.mustering.pick.ids()).is_equal(pick.ids())
	_game.expeditions.mustering.clear()
	assert_bool(_game.expeditions.to_dict().has("mustering")).is_false()
	assert_array(ExpeditionsState.validate_dict(_game.expeditions.to_dict())).is_empty()


func test_a_team_waiting_when_the_wormhole_closes_stays_mustered() -> void:
	_open_wormhole()
	var pick: TeamPick = _pick()
	_sim.submit(SendTeamCommand.create(pick))
	if not _game.expeditions.mustering.is_active():
		return
	_sim.submit(CloseWormholeCommand.new())
	Fixture.advance(_sim, 120)
	assert_bool(_game.expeditions.any_out()).is_false()
	assert_bool(_game.expeditions.mustering.is_active()).is_true()


func test_releasing_a_member_drops_the_mustering() -> void:
	_open_wormhole()
	var pick: TeamPick = _pick()
	_sim.submit(SendTeamCommand.create(pick))
	if not _game.expeditions.mustering.is_active():
		return
	_sim.submit(ReleaseCommand.create(pick.leader_id))
	assert_bool(_game.expeditions.mustering.is_active()).is_false()


func test_a_mission_order_from_a_closed_gate_dials_only_when_gathered() -> void:
	var pick: TeamPick = _pick()
	if MusterRules.gathered(_game, pick.ids()):
		return
	var address: GateAddress = DialFixture.address_of(_game.galaxy, Fixture.WORLD_ID)
	_game.power.stored_mwh = 100000.0
	var order: CommandResult = _sim.submit(
		OrderMissionCommand.create(address, Fixture.WORLD_ID, pick)
	)
	assert_bool(order.is_ok).is_true()
	assert_int(_game.expeditions.order.phase).is_equal(MissionOrder.Phase.WAIT_CHARGE)
	assert_int(_game.gate.mode).is_equal(GateState.RingMode.IDLE)
	for tick: int in 120:
		Fixture.advance(_sim, 1)
		if _game.gate.mode != GateState.RingMode.IDLE:
			assert_bool(MusterRules.gathered(_game, pick.ids())).is_true()
			break
	assert_int(_game.gate.mode).is_not_equal(GateState.RingMode.IDLE)


func test_a_team_back_from_the_ring_starts_in_the_gate_room_and_walks_home() -> void:
	Fixture.set_trip(_game, ExpeditionState.Purpose.SCIENTIFIC, Fixture.WORLD_ID)
	var member: PersonState = _game.staff.find_person(_game.expedition.leader_id)
	member.room_id = WalkRules.first_room(_game, &"room_control").id
	Fixture.advance(_sim, 1)
	assert_int(member.walk_state).is_equal(PersonState.WalkState.AWAY)
	_game.expedition.coming_home = true
	for tick: int in 5:
		if member.walk_state == PersonState.WalkState.AWAY:
			Fixture.advance(_sim, 1)
	assert_bool(_game.expeditions.any_out()).is_false()
	assert_int(member.purpose).is_equal(PersonState.Purpose.HOME)
	assert_object(ShiftRules.room_at(_game, member)).is_same(_gate())
	Fixture.advance(_sim, 90)
	assert_bool(_in_gate(member)).is_false()
	assert_object(ShiftRules.room_at(_game, member)).is_same(
		WalkRules.first_room(_game, &"room_control")
	)


## The whole trip: pick a team, wait while they walk, GO, the trip leaves, comes back and
## everyone walks home to their rooms.
func test_flow_pick_a_team_wait_go_return_and_walk_home() -> void:
	_open_wormhole()
	var pick: TeamPick = _pick()
	for person_id: StringName in pick.ids():
		# Only people who work in no room can go (owner playtest 2026-12-17).
		_game.staff.find_person(person_id).room_id = &""
		assert_str(_sim.submit(MusterCommand.create(person_id)).error_code).is_empty()
	for tick: int in 120:
		if MusterRules.gathered(_game, pick.ids()):
			break
		Fixture.advance(_sim, 1)
	assert_bool(MusterRules.gathered(_game, pick.ids())).is_true()
	assert_bool(_game.expeditions.any_out()).is_false()
	var result: CommandResult = _sim.submit(SendTeamCommand.create(pick))
	assert_str(result.error_code).is_empty()
	assert_bool(_game.expeditions.any_out()).is_true()
	_sim.submit(CloseWormholeCommand.new())
	for tick: int in 3 * 1440:
		if not _game.expeditions.any_out():
			break
		Fixture.advance(_sim, 1)
	assert_bool(_game.expeditions.any_out()).is_false()
	Fixture.advance(_sim, 200)
	for person_id: StringName in pick.ids():
		var person: PersonState = _game.staff.find_person(person_id)
		assert_bool(person.purpose == PersonState.Purpose.MUSTER).is_false()
		assert_bool(person.walk_state == PersonState.WalkState.AWAY).is_false()


func _open_wormhole() -> void:
	_game.power.stored_mwh = 100000.0
	var address: GateAddress = DialFixture.address_of(_game.galaxy, Fixture.WORLD_ID)
	_sim.submit(DialCommand.create(address))
	Fixture.advance(_sim, 40)


## A save holds people called by a sheet that is not open any more, or by a trip that turned back
## at once (playtest 2026-12-31); a team marked to leave stays called.
func test_loading_releases_only_people_nobody_is_waiting_for() -> void:
	var pick: TeamPick = _pick()
	MusterRules.call_team(_game, pick.ids())
	MusterRules.release_strays(_game)
	for person_id: StringName in pick.ids():
		assert_int(_game.staff.find_person(person_id).purpose).is_not_equal(
			PersonState.Purpose.MUSTER
		)
	MusterRules.call_team(_game, pick.ids())
	_game.expeditions.mustering.start(pick, Fixture.WORLD_ID, _game.clock.tick)
	MusterRules.release_strays(_game)
	for person_id: StringName in pick.ids():
		assert_int(_game.staff.find_person(person_id).purpose).is_equal(PersonState.Purpose.MUSTER)
