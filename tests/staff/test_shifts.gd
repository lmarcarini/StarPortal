## Shifts, rest and drifting in the simulation (M16-06): the day and night rule, beds, breaks that
## never empty a room, how much of the day people are at their posts, chatting, determinism.
## Bible: docs/content/base-3d.md section 7
extends GdUnitTestSuite

const HOUR: int = 60
const DAY: int = 1440

var _state: GameState
var _system: WalkSystem
var _control: RoomState


func before_test() -> void:
	_new_base()


# The grown base's lift stands off Level 1's spine: three corridor cells join them.
func _new_base() -> void:
	_state = ConstructionFixture.grown()
	var lift: Vector2i = ConstructionFixture.GROWN_LIFT
	for y: int in range(StartingBase.SPINE_ROW + 1, lift.y):
		_state.base.add_room(StartingBase.CORRIDOR_DEF, 1, Vector2i(lift.x, y))
	RoomDoors.assign_placed(_state.base, _state.room_defs, _state.base.rooms)
	_state.staff.people.clear()
	_system = WalkSystem.new()
	_control = WalkRules.first_room(_state, &"room_control")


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


func _room_of(person: PersonState) -> RoomState:
	return ShiftRules.room_at(_state, person)


# People whose id puts them on (or off) the night shift, assigned to [param room].
func _people(room: RoomState, count: int, night_shift: bool) -> Array[PersonState]:
	var found: Array[PersonState] = []
	while found.size() < count:
		var person: PersonState = _person(room)
		if ShiftRules.on_shift(person.id, 2) == night_shift:
			found.append(person)
		else:
			_state.staff.people.erase(person)
	return found


func test_the_shift_rule_is_the_same_every_hour_of_the_day_and_the_night() -> void:
	var share: int = 0
	for index: int in 400:
		var id := StringName("person_%d" % index)
		for hour: int in range(ShiftRules.MORNING_HOUR, ShiftRules.NIGHT_HOUR):
			assert_bool(ShiftRules.on_shift(id, hour)).is_true()
		var first: bool = ShiftRules.on_shift(id, ShiftRules.NIGHT_HOUR)
		for hour: int in [23, 0, 1, 2, 5]:
			assert_bool(ShiftRules.on_shift(id, hour)).is_equal(first)
		share += 1 if first else 0
	assert_int(share).is_between(70, 130)
	assert_bool(ShiftRules.is_night(22)).is_true()
	assert_bool(ShiftRules.is_night(5)).is_true()
	assert_bool(ShiftRules.is_night(6)).is_false()
	assert_bool(ShiftRules.is_night(21)).is_false()


func test_the_id_hash_is_fixed() -> void:
	assert_int(ShiftRules.id_hash(&"")).is_equal(0x811c9dc5)
	assert_int(ShiftRules.id_hash(&"a")).is_equal(0xe40c292c)


func test_at_night_off_shift_people_rest_and_in_the_morning_they_go_back() -> void:
	_state.clock.tick = 18 * HOUR
	var off: PersonState = _people(_control, 1, false)[0]
	var on: PersonState = _people(_control, 1, true)[0]
	_run(2)
	assert_object(_room_of(off)).is_same(_control)
	_run(5 * HOUR)
	assert_str(_room_of(off).def_id).is_equal("room_quarters")
	assert_int(off.purpose).is_equal(PersonState.Purpose.REST)
	assert_object(_room_of(on)).is_same(_control)
	_run(DAY - 5 * HOUR)
	_state.clock.tick = DAY + 5 * HOUR + 59
	_run(1)
	_run(HOUR)
	assert_object(_room_of(off)).is_same(_control)
	assert_int(off.purpose).is_equal(PersonState.Purpose.WORK)


func test_unassigned_people_rest_by_day_too() -> void:
	_state.clock.tick = 12 * HOUR
	var person: PersonState = _person()
	_run(HOUR)
	assert_str(_room_of(person).def_id).is_equal("room_quarters")


func test_no_quarters_holds_more_resters_than_beds() -> void:
	_state.clock.tick = 12 * HOUR
	var quarters: Array[RoomState] = []
	var beds: int = 0
	for room: RoomState in _state.base.rooms:
		if room.def_id == &"room_quarters":
			quarters.append(room)
			beds += _state.room_defs[room.def_id].beds
	for index: int in beds + 6:
		var person: PersonState = _person()
		person.place(WalkRules.first_cell(_state, _control))
	for tick: int in 120:
		_run(1)
		for room: RoomState in quarters:
			var inside: int = 0
			for person: PersonState in _state.staff.people:
				inside += 1 if _room_of(person) == room else 0
			assert_int(inside).is_less_equal(_state.room_defs[room.def_id].beds)
	var resting: int = 0
	for person: PersonState in _state.staff.people:
		resting += (
			1 if _room_of(person) != null and _room_of(person).def_id == &"room_quarters" else 0
		)
	assert_int(resting).is_equal(beds)


func test_with_no_quarters_people_rest_where_they_are() -> void:
	for room: RoomState in _state.base.rooms.duplicate():
		if room.def_id == &"room_quarters":
			_state.base.remove_room(room.id)
	_state.clock.tick = 23 * HOUR
	var person: PersonState = _people(_control, 1, false)[0]
	_run(3 * HOUR)
	assert_object(_room_of(person)).is_same(_control)
	assert_int(person.walk_state).is_equal(PersonState.WalkState.AT_ROOM)
	assert_int(person.purpose).is_equal(PersonState.Purpose.REST)


func test_breaks_never_empty_a_room() -> void:
	_state.balance = _state.balance.duplicate()
	_state.balance.break_chance_per_hour = 1.0
	_state.clock.tick = 7 * HOUR
	var pair: Array[PersonState] = [_person(_control), _person(_control)]
	var alone: PersonState = _person(WalkRules.first_room(_state, &"room_research_lab"))
	var breaks: int = 0
	for tick: int in 14 * HOUR:
		_run(1)
		var present: int = 0
		for person: PersonState in pair:
			present += 1 if _present_in(person, _control) else 0
			breaks += 1 if ShiftRules.on_break(person) else 0
		assert_int(present).is_greater_equal(1)
		assert_bool(ShiftRules.on_break(alone)).is_false()
	assert_int(breaks).is_greater(0)


func _present_in(person: PersonState, room: RoomState) -> bool:
	var staying: bool = person.walk_state == PersonState.WalkState.AT_ROOM
	return staying and _room_of(person) == room and not ShiftRules.on_break(person)


func test_over_a_day_presence_by_day_is_about_98_percent() -> void:
	_state.clock.tick = 6 * HOUR
	var lab: RoomState = _state.base.add_room(&"room_research_lab", 2, Vector2i(18, 12))
	var shop: RoomState = _state.base.add_room(&"room_workshop", 2, Vector2i(23, 11))
	RoomDoors.assign_placed(_state.base, _state.room_defs, _state.base.rooms)
	var labs: Array[RoomState] = [_control, lab, shop]
	var people: Array[PersonState] = []
	for room: RoomState in labs:
		for index: int in 4:
			people.append(_person(room))
	_run(2 * HOUR)
	var seen: int = 0
	var here: int = 0
	for day: int in 3:
		for tick: int in 14 * HOUR:
			_run(1)
			for person: PersonState in people:
				seen += 1
				here += 1 if _room_of(person) == _state.base.find_room(person.room_id) else 0
		_run(10 * HOUR)
	var share: float = float(here) / float(seen)
	assert_float(share).is_between(0.95, 0.995)


func test_chatting_is_two_people_on_a_break_in_the_same_corridor_cell() -> void:
	var corridor: Vector3i = WalkRules.NO_CELL
	for room: RoomState in _state.base.rooms:
		if room.def_id == WalkRules.CORRIDOR_DEF:
			corridor = WalkRules.first_cell(_state, room)
			break
	var one: PersonState = _person(_control)
	var two: PersonState = _person(_control)
	for person: PersonState in [one, two]:
		person.place(corridor)
		person.purpose = PersonState.Purpose.DRIFT
	assert_bool(ShiftRules.chatting(_state, one)).is_true()
	assert_bool(ShiftRules.chatting(_state, two)).is_true()
	two.purpose = PersonState.Purpose.WORK
	assert_bool(ShiftRules.chatting(_state, one)).is_false()
	two.purpose = PersonState.Purpose.DRIFT
	two.place(WalkRules.first_cell(_state, _control))
	assert_bool(ShiftRules.chatting(_state, one)).is_false()
	assert_bool(ShiftRules.chatting(_state, two)).is_false()


func _positions() -> Array[Vector3i]:
	_new_base()
	_state.balance = _state.balance.duplicate()
	_state.balance.break_chance_per_hour = 0.3
	_state.clock.tick = 6 * HOUR
	var lab: RoomState = WalkRules.first_room(_state, &"room_research_lab")
	var people: Array[PersonState] = []
	for index: int in 6:
		people.append(_person(_control if index % 2 == 0 else lab))
	_person()
	_run(3 * DAY)
	var found: Array[Vector3i] = []
	for person: PersonState in _state.staff.people:
		found.append(person.pos())
	return found


func test_the_same_seed_gives_the_same_positions_after_three_days() -> void:
	assert_array(_positions()).is_equal(_positions())
