## M16 The 3D base's rules end to end, with no UI: from a fresh start (GameStart, then
## GameSetup) a room is built beside a corridor and gets its door; the door is taken away and
## given back; a person is assigned, walks, and only then counts as present; a night passes and
## whoever is off shift rests in Quarters and comes back; then, on the expedition fixture's base,
## a team is picked, musters at the Gate Room, goes on GO, returns and everyone walks home.
## A short incursion through a sealed blast room door is covered by tests/base/test_room_blast.gd
## and the incursion suites; it is left out here (soak bot and soak tests are not touched).
## Bible: docs/content/base-3d.md section 10
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const MAX_TICKS: int = 3000
const HOUR: int = 60
const DAY: int = 1440

var _simulation: Simulation = null


func before_test() -> void:
	TranslationServer.set_locale("en")
	var defs: GameDefs = GameDefs.from_registry(Registry)
	GameStart.start_new(11)
	var state: GameState = GameStart.take_state(11, defs.balance)
	var built: Result = GameSetup.build_new(state, defs)
	assert_bool(built.is_ok).override_failure_message(str(built.detail)).is_true()
	_simulation = built.value
	state.budget.funds_k = 20000


func after_test() -> void:
	GameStart.reset()


func _state() -> GameState:
	return _simulation.state


func test_the_base_flow_from_a_fresh_start() -> void:
	var quarters: RoomState = _build_next_to_a_corridor()
	_door_off_and_on(quarters)
	var worker: PersonState = _assign_and_walk()
	_a_night_passes(worker)


func test_a_team_musters_goes_and_walks_home() -> void:
	var game: GameState = Fixture.state()
	RoomDoors.assign_placed(game.base, game.room_defs, game.base.rooms)
	var expedition := ExpeditionSystem.new()
	expedition.resolve_day = func(_s: GameState, _d: int, _r: RandomNumberGenerator) -> String:
		return ExpeditionState.DAY_OK
	var systems: Array[SimSystem] = [
		PowerSystem.new(game.balance),
		GateSystem.new(),
		MissionOrderSystem.new(),
		ProbeSystem.new(),
		expedition,
		StaffCareSystem.new(),
		WalkSystem.new(),
	]
	var sim := Simulation.new(game, systems)
	game.clock.tick = 12 * HOUR
	Fixture.advance(sim, 1)
	game.power.stored_mwh = 100000.0
	var address: GateAddress = preload("res://tests/gate/dial_fixture.gd").address_of(
		game.galaxy, Fixture.WORLD_ID
	)
	sim.submit(DialCommand.create(address))
	Fixture.advance(sim, 40)
	var pick: TeamPick = Fixture.team(game)
	assert_bool(sim.submit(SendTeamCommand.create(pick)).is_ok).is_true()
	assert_bool(game.expeditions.any_out() or game.expeditions.mustering.is_active()).is_true()
	for tick: int in 300:
		if game.expeditions.any_out():
			break
		Fixture.advance(sim, 1)
	assert_bool(game.expeditions.any_out()).is_true()
	assert_bool(MusterRules.gathered(game, pick.ids())).is_true()
	for tick: int in 12 * DAY:
		if not game.expeditions.any_out():
			break
		Fixture.advance(sim, 1)
	assert_bool(game.expeditions.any_out()).is_false()
	Fixture.advance(sim, 400)
	for person_id: StringName in pick.ids():
		var person: PersonState = game.staff.find_person(person_id)
		if person.lent:
			continue
		var note: String = (
			"%s purpose %d walk %d" % [person.name, person.purpose, person.walk_state]
		)
		(
			assert_bool(person.walk_state == PersonState.WalkState.AT_ROOM)
			. override_failure_message(note)
			. is_true()
		)
		assert_int(person.purpose).override_failure_message(note).is_not_equal(
			PersonState.Purpose.MUSTER
		)


func _build_next_to_a_corridor() -> RoomState:
	var state: GameState = _state()
	var gate: RoomState = BaseSpots.gate_room(state.base)
	var target: Rect2i = BaseRules.footprint(gate, state.room_defs[gate.def_id])
	var spot: Vector2i = BaseSpots.nearest_spot(
		state.base, state.room_defs, &"room_quarters", gate.level, target
	)
	var result: CommandResult = _simulation.submit(
		PlaceRoomCommand.create(&"room_quarters", gate.level, spot)
	)
	assert_bool(result.is_ok).override_failure_message(str(result.error_code)).is_true()
	var room: RoomState = state.base.rooms[-1]
	assert_int(room.doors.size()).is_equal(1)
	assert_bool(RoomDoors.has_no_way_in(room)).is_false()
	_until(func() -> bool: return room.is_built())
	return room


func _door_off_and_on(room: RoomState) -> void:
	var door: RoomDoorState = room.doors[0]
	var removed: CommandResult = _simulation.submit(
		RemoveRoomDoorCommand.create(room.id, door.cell, door.side)
	)
	assert_bool(removed.is_ok).is_true()
	assert_bool(RoomDoors.has_no_way_in(room)).is_true()
	var added: CommandResult = _simulation.submit(
		AddRoomDoorCommand.create(room.id, door.cell, door.side)
	)
	assert_bool(added.is_ok).is_true()
	assert_int(room.doors.size()).is_equal(1)
	assert_bool(RoomDoors.has_no_way_in(room)).is_false()


# Three people assigned to the Control Room (day and night shift people among them).
func _assign_and_walk() -> PersonState:
	var state: GameState = _state()
	var control: RoomState = WalkRules.first_room(state, &"room_control")
	state.clock.tick = DAY + 12 * HOUR
	var found: PersonState = null
	for index: int in 2:
		var person := PersonState.new()
		person.name = "Worker %d" % index
		person.role = StartingStaff.ANALYST
		person.skill = 3
		state.staff.add_person(person)
		var result: CommandResult = _simulation.submit(
			AssignStaffCommand.create(person.id, control.id)
		)
		assert_bool(result.is_ok).override_failure_message(str(result.error_code)).is_true()
		if found == null and not ShiftRules.on_shift(person.id, 2):
			found = person
	if found == null:
		found = state.staff.people[-1]
	_until(func() -> bool: return StaffRules.is_present(state, found, control))
	assert_int(found.walk_state).is_equal(PersonState.WalkState.AT_ROOM)
	return found


func _a_night_passes(worker: PersonState) -> void:
	var state: GameState = _state()
	var control: RoomState = WalkRules.first_room(state, &"room_control")
	if ShiftRules.on_shift(worker.id, 2):
		return
	state.clock.tick = 2 * DAY + 1 * HOUR
	_until(func() -> bool: return _in_quarters(worker))
	assert_bool(_in_quarters(worker)).is_true()
	state.clock.tick = 3 * DAY + 9 * HOUR
	_until(func() -> bool: return StaffRules.is_present(state, worker, control))
	assert_bool(StaffRules.is_present(state, worker, control)).is_true()


func _in_quarters(person: PersonState) -> bool:
	var room: RoomState = ShiftRules.room_at(_state(), person)
	return (
		room != null
		and room.def_id == &"room_quarters"
		and person.walk_state == PersonState.WalkState.AT_ROOM
	)


func _until(done: Callable) -> void:
	for tick: int in MAX_TICKS:
		if done.call():
			return
		_simulation.advance_tick()
	assert_bool(done.call()).override_failure_message("waited too long").is_true()
