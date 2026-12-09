## People walking in the simulation (M16-04): placement, assigning and unassigning send people
## walking at the squads' speed, injured people at half, away people stay away, a sealed
## bulkhead makes them wait and retry, the walk saves, and the same commands give the same
## positions.
## Bible: docs/content/base-3d.md sections 6 and 9
extends GdUnitTestSuite

## Noon: the day shift, so nobody rests for the night.
const NOON: int = 12 * 60

var _state: GameState
var _system: WalkSystem
var _control: RoomState
var _upper_quarters: RoomState


func before_test() -> void:
	_state = ConstructionFixture.grown()
	_join_lift()
	_system = WalkSystem.new()
	_control = WalkRules.first_room(_state, &"room_control")
	_upper_quarters = _quarters_on(2)
	_state.clock.tick = NOON


# The grown base's lift stands off Level 1's spine: three corridor cells join them.
func _join_lift() -> void:
	var lift: Vector2i = ConstructionFixture.GROWN_LIFT
	for y: int in range(StartingBase.SPINE_ROW + 1, lift.y):
		_state.base.add_room(StartingBase.CORRIDOR_DEF, 1, Vector2i(lift.x, y))
	RoomDoors.assign_placed(_state.base, _state.room_defs, _state.base.rooms)


func _quarters_on(level: int) -> RoomState:
	for room: RoomState in _state.base.rooms:
		if room.def_id == &"room_quarters" and room.level == level:
			return room
	return null


func _person(room: RoomState = null) -> PersonState:
	var person := PersonState.new()
	person.name = "Walker"
	person.role = &"role_scientist"
	person.skill = 3
	if room != null:
		person.room_id = room.id
	return _state.staff.add_person(person)


func _run(ticks: int) -> void:
	for index: int in ticks:
		_system.tick(_state)
		_state.clock.tick += 1


func _room_at(person: PersonState) -> RoomState:
	return BasePaths.occupancy(_state.base, _state.room_defs).get(person.pos())


func test_a_person_with_no_position_is_put_in_their_room() -> void:
	var person: PersonState = _person(_control)
	_run(1)
	assert_int(person.walk_state).is_equal(PersonState.WalkState.AT_ROOM)
	assert_object(_room_at(person)).is_same(_control)
	assert_vector(person.pos()).is_equal(WalkRules.first_cell(_state, _control))


func test_an_unassigned_person_without_a_position_is_put_in_a_quarters() -> void:
	var person: PersonState = _person()
	_run(1)
	assert_str(_room_at(person).def_id).is_equal("room_quarters")
	assert_int(person.walk_state).is_equal(PersonState.WalkState.AT_ROOM)


func test_with_no_quarters_a_person_goes_to_the_control_room() -> void:
	for room: RoomState in _state.base.rooms.duplicate():
		if room.def_id == &"room_quarters":
			_state.base.remove_room(room.id)
	var person: PersonState = _person()
	_run(1)
	assert_object(_room_at(person)).is_same(_control)


func test_the_entrance_is_the_first_lift_cell_on_level_one() -> void:
	var entrance: Vector3i = WalkRules.entrance(_state)
	assert_int(entrance.z).is_equal(1)
	assert_vector(Vector2i(entrance.x, entrance.y)).is_equal(ConstructionFixture.GROWN_LIFT)


func test_assigning_sends_a_person_walking_two_cells_a_tick() -> void:
	var person: PersonState = _person(_control)
	_run(1)
	person.room_id = _upper_quarters.id
	var start: Vector3i = person.pos()
	_run(1)
	assert_int(person.walk_state).is_equal(PersonState.WalkState.WALKING)
	assert_int(person.purpose).is_equal(PersonState.Purpose.WORK)
	var moved: int = BasePaths.walking_distance(_state.base, start, person.pos(), _state.room_defs)
	assert_int(moved).is_equal(2)


func test_arrival_sets_at_room_in_the_assigned_room_across_levels() -> void:
	var person: PersonState = _person(_control)
	_run(1)
	person.room_id = _upper_quarters.id
	var start: Vector3i = person.pos()
	var target: Vector3i = WalkRules.first_cell(_state, _upper_quarters)
	var steps: int = BasePaths.walking_distance(_state.base, start, target, _state.room_defs)
	assert_int(steps).is_greater(0)
	var ticks: int = 0
	while person.walk_state == PersonState.WalkState.WALKING or ticks == 0:
		_run(1)
		ticks += 1
		assert_int(ticks).is_less(200)
	assert_int(person.walk_state).is_equal(PersonState.WalkState.AT_ROOM)
	assert_vector(person.pos()).is_equal(target)
	assert_int(ticks).is_greater_equal((steps + 1) / 2)


func test_a_level_change_costs_a_tick_per_level() -> void:
	var lift := Vector3i(ConstructionFixture.GROWN_LIFT.x, ConstructionFixture.GROWN_LIFT.y, 1)
	var path := PackedVector3Array(
		[Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, 2), Vector3(2, 0, 2)]
	)
	assert_int(lift.z).is_equal(1)
	assert_int(PathStepper.advance(path, 0, 2, 2)).is_equal(1)
	assert_int(PathStepper.advance(path, 1, 2, 2)).is_equal(2)
	assert_int(PathStepper.advance(path, 2, 2, 2)).is_equal(3)


func test_an_injured_person_walks_one_cell_a_tick() -> void:
	var person: PersonState = _person(_control)
	_run(1)
	person.injury = PersonState.Injury.LIGHT
	person.room_id = _upper_quarters.id
	_run(1)
	var start: Vector3i = person.pos()
	_run(1)
	var moved: int = BasePaths.walking_distance(_state.base, start, person.pos(), _state.room_defs)
	assert_int(moved).is_equal(1)


func test_unassigning_sends_a_person_to_the_nearest_quarters() -> void:
	_state.base.add_room(&"room_quarters", 1, Vector2i(24, 11))
	RoomDoors.assign_placed(_state.base, _state.room_defs, _state.base.rooms)
	var person: PersonState = _person(_control)
	_run(1)
	person.room_id = &""
	_run(60)
	assert_int(person.walk_state).is_equal(PersonState.WalkState.AT_ROOM)
	assert_int(person.purpose).is_equal(PersonState.Purpose.REST)
	assert_str(_room_at(person).def_id).is_equal("room_quarters")
	assert_int(person.level).is_equal(1)


func test_lent_and_expedition_people_are_away() -> void:
	var lent: PersonState = _person(_control)
	lent.lent = true
	var out: PersonState = _person(_control)
	var team: ExpeditionState = _state.expeditions.free_slot()
	team.mode = ExpeditionState.Mode.AWAY
	team.leader_id = out.id
	_run(1)
	assert_int(lent.walk_state).is_equal(PersonState.WalkState.AWAY)
	assert_int(out.walk_state).is_equal(PersonState.WalkState.AWAY)
	team.mode = ExpeditionState.Mode.IDLE
	team.leader_id = &""
	_run(1)
	assert_int(out.walk_state).is_not_equal(PersonState.WalkState.AWAY)
	assert_bool(out.has_position()).is_true()


func test_a_sealed_bulkhead_makes_a_person_wait_and_retry() -> void:
	var person: PersonState = _person(_control)
	_run(1)
	var door := DoorState.new()
	door.cell = Vector2i(ConstructionFixture.GROWN_LIFT.x - 1, StartingBase.SPINE_ROW)
	door.level = 1
	door.mode = DoorState.Mode.SEALED
	_state.base.doors.append(door)
	person.room_id = _upper_quarters.id
	_run(30)
	assert_int(person.walk_state).is_equal(PersonState.WalkState.WALKING)
	var stuck: Vector3i = person.pos()
	_run(5)
	assert_vector(person.pos()).is_equal(stuck)
	door.mode = DoorState.Mode.OPEN
	_run(100)
	assert_int(person.walk_state).is_equal(PersonState.WalkState.AT_ROOM)
	assert_object(_room_at(person)).is_same(_upper_quarters)


func test_the_walk_saves_and_old_saves_without_it_load() -> void:
	var person: PersonState = _person(_control)
	_run(1)
	person.room_id = _upper_quarters.id
	_run(3)
	var data: Dictionary = person.to_dict()
	assert_array(PersonState.validate_dict(data)).is_empty()
	var loaded: PersonState = PersonState.from_dict(data)
	assert_vector(loaded.pos()).is_equal(person.pos())
	assert_int(loaded.walk_state).is_equal(person.walk_state)
	assert_int(loaded.purpose).is_equal(person.purpose)
	assert_vector(loaded.dest_pos()).is_equal(person.dest_pos())
	for key: String in ["cell", "level", "walk_state", "purpose", "dest", "path_index"]:
		data.erase(key)
	assert_array(PersonState.validate_dict(data)).is_empty()
	assert_bool(PersonState.from_dict(data).has_position()).is_false()
	data["walk_state"] = "flying"
	assert_array(PersonState.validate_dict(data)).is_not_empty()


func test_a_loaded_walker_finds_its_path_again() -> void:
	var person: PersonState = _person(_control)
	_run(1)
	person.room_id = _upper_quarters.id
	_run(3)
	var loaded: PersonState = PersonState.from_dict(person.to_dict())
	_state.staff.remove_person(person.id)
	_state.staff.people.append(loaded)
	_system = WalkSystem.new()
	_run(100)
	assert_int(loaded.walk_state).is_equal(PersonState.WalkState.AT_ROOM)
	assert_object(_room_at(loaded)).is_same(_upper_quarters)


func _scenario() -> Array[Vector3i]:
	_state = ConstructionFixture.grown()
	_join_lift()
	_system = WalkSystem.new()
	_control = WalkRules.first_room(_state, &"room_control")
	_upper_quarters = _quarters_on(2)
	_state.clock.tick = NOON
	var people: Array[PersonState] = [_person(_control), _person(), _person(_upper_quarters)]
	_run(5)
	people[0].room_id = _upper_quarters.id
	people[2].room_id = &""
	people[1].room_id = _control.id
	people[1].injury = PersonState.Injury.SERIOUS
	_run(3 * TimeMath.TICKS_PER_DAY)
	var found: Array[Vector3i] = []
	for person: PersonState in people:
		found.append(person.pos())
	return found


func test_same_commands_give_the_same_positions_after_three_days() -> void:
	assert_array(_scenario()).is_equal(_scenario())
