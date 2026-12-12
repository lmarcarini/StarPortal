## The people of the base in 3D (M16-13): a figure for each person on the level shown and not
## away, at the simulation's cell centre between ticks, on stable work spots at work, facing each
## other when chatting, and picked from the screen.
## Design: docs/content/base-3d.md section 4
extends GdUnitTestSuite

## Noon: the day shift, so nobody rests for the night.
const NOON: int = 12 * 60

var _state: GameState
var _system: WalkSystem
var _control: RoomState
var _upper_quarters: RoomState
var _dressing: BaseDressing3D
var _people: BasePeople3D
var _camera: BaseCamera


func before_test() -> void:
	_state = ConstructionFixture.grown()
	var lift: Vector2i = ConstructionFixture.GROWN_LIFT
	for y: int in range(StartingBase.SPINE_ROW + 1, lift.y):
		_state.base.add_room(StartingBase.CORRIDOR_DEF, 1, Vector2i(lift.x, y))
	RoomDoors.assign_placed(_state.base, _state.room_defs, _state.base.rooms)
	_system = WalkSystem.new()
	_control = WalkRules.first_room(_state, &"room_control")
	_upper_quarters = _quarters_on(2)
	_state.clock.tick = NOON
	_dressing = auto_free(BaseDressing3D.new())
	add_child(_dressing)
	_dressing.setup(_state.base, _state.room_defs, 1)
	_camera = auto_free(BaseCamera.new())
	_camera.frame(Rect2(-1.5, -1.5, 96.0, 54.0), 16.0 / 9.0)
	add_child(_camera)
	_people = auto_free(BasePeople3D.new())
	add_child(_people)
	_people.bind(_dressing, _camera)
	_people.show_level(1)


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
	person.appearance = AppearanceRules.roll_seeded("p%d" % _state.staff.people.size(), "science")
	if room != null:
		person.room_id = room.id
	return _state.staff.add_person(person)


func _run(ticks: int) -> void:
	for index: int in ticks:
		_system.tick(_state)
		_state.clock.tick += 1


func _centre(cell: Vector3i) -> Vector3:
	return BaseKit.cell_center(Vector2i(cell.x, cell.y))


# People on [param level] that are placed and not away (those the roster has: the grown base's
# staff and the test's).
func _expected(level: int) -> int:
	var total: int = 0
	for person: PersonState in _state.staff.people:
		var there: bool = person.has_position() and person.level == level
		total += 1 if there and person.walk_state != PersonState.WalkState.AWAY else 0
	return total


func test_a_figure_for_each_person_on_the_level_shown_and_not_away() -> void:
	var upstairs: PersonState = _person(_upper_quarters)
	var here_a: PersonState = _person(_control)
	var here_b: PersonState = _person(_control)
	var away: PersonState = _person(_control)
	_run(1)
	away.walk_state = PersonState.WalkState.AWAY
	_people.step(_state, 0.0, 1.0)
	assert_int(_people.shown_count()).is_equal(_expected(1))
	assert_int(_expected(1)).is_greater(1)
	assert_bool(_people.figure_of(here_a.id).visible).is_true()
	assert_bool(_people.figure_of(here_b.id).visible).is_true()
	assert_object(_people.figure_of(away.id)).is_null()
	assert_int(upstairs.level).is_equal(2)
	assert_bool(_people.figure_of(upstairs.id).visible).is_false()
	assert_object(_people.figure_of(upstairs.id).sprite).is_null()
	_people.show_level(2)
	_people.step(_state, 0.0, 1.0)
	assert_int(_people.shown_count()).is_equal(_expected(2))
	assert_bool(_people.figure_of(upstairs.id).visible).is_true()


func test_a_walking_figure_is_at_the_interpolated_cell_centre() -> void:
	var person: PersonState = _person(_control)
	_run(1)
	_people.step(_state, 0.0, 1.0)
	person.room_id = WalkRules.first_room(_state, &"room_gate").id
	_run(1)
	var after: Vector3i = person.pos()
	assert_int(person.walk_state).is_equal(PersonState.WalkState.WALKING)
	_people.step(_state, 0.0, 0.0)
	_people.step(_state, 10.0, 0.0)
	var figure: PersonFigure = _people.figure_of(person.id)
	assert_bool(figure.visible).is_true()
	assert_bool(figure.gliding).is_false()
	var start: Vector3 = figure.shown
	_people.step(_state, 0.0, 1.0)
	assert_vector(figure.shown).is_equal_approx(_centre(after), Vector3(0.01, 0.01, 0.01))
	assert_vector(figure.sprite.position).is_equal_approx(figure.shown, Vector3(0.01, 0.01, 0.01))
	assert_float(start.distance_to(figure.shown)).is_greater(BaseKit.CELL_M)
	_people.step(_state, 0.0, 0.5)
	var middle: Vector3 = figure.shown
	assert_float(middle.distance_to(start)).is_greater(0.1)
	assert_float(middle.distance_to(_centre(after))).is_greater(0.1)


func test_a_person_at_work_stands_on_their_rank_work_spot() -> void:
	for _i: int in 3:
		_person(_control)
	_run(1)
	_people.step(_state, 0.0, 1.0)
	var ids: Array[StringName] = _assigned_ids()
	var spots: Array[Dictionary] = _dressing.work_spots(_control)
	assert_int(spots.size()).is_greater(1)
	assert_int(ids.size()).is_greater(spots.size())
	for rank: int in ids.size():
		var want: Vector3 = spots[rank % spots.size()]["position"]
		var figure: PersonFigure = _people.figure_of(ids[rank])
		assert_vector(figure.shown).is_equal_approx(want, Vector3(0.01, 0.01, 0.01))
	var first: Vector3 = _people.figure_of(ids[0]).shown
	_person(_control)
	_run(1)
	_people.step(_state, 0.0, 1.0)
	assert_vector(_people.figure_of(ids[0]).shown).is_equal(first)


# The ids of the people assigned to the Control Room, sorted.
func _assigned_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for person: PersonState in StaffRules.assigned(_state, _control):
		ids.append(person.id)
	ids.sort()
	return ids


func test_a_room_without_work_spots_uses_a_grid_over_its_floor() -> void:
	var gate: RoomState = WalkRules.first_room(_state, &"room_gate")
	assert_object(gate).is_not_null()
	assert_int(_dressing.work_spots(gate).size()).is_equal(0)
	var person: PersonState = _person(gate)
	_run(1)
	_people.step(_state, 0.0, 1.0)
	var def: RoomDef = _state.room_defs[gate.def_id]
	var area: Rect2i = BaseRules.footprint(gate, def)
	var spot: Vector2 = PlanPicker.to_spot(_people.figure_of(person.id).shown)
	assert_bool(Rect2(area).has_point(spot)).is_true()


func test_two_people_chatting_face_each_other() -> void:
	var a: PersonState = _person(_control)
	var b: PersonState = _person(_control)
	_run(1)
	var hangout: Vector3i = ShiftRules.break_targets(_state, a).back()
	for person: PersonState in [a, b]:
		person.place(hangout)
		person.walk_state = PersonState.WalkState.AT_ROOM
		person.purpose = PersonState.Purpose.DRIFT
	assert_bool(ShiftRules.chatting(_state, a)).is_true()
	_people.step(_state, 0.0, 1.0)
	_people.step(_state, 0.0, 1.0)
	var fa: PersonFigure = _people.figure_of(a.id)
	var fb: PersonFigure = _people.figure_of(b.id)
	var between: Vector3 = fb.shown - fa.shown
	assert_float(between.length()).is_greater(0.5)
	assert_float(fa.face.dot(between.normalized())).is_greater(0.99)
	assert_float(fb.face.dot(-between.normalized())).is_greater(0.99)


func test_a_point_on_a_figure_picks_its_person() -> void:
	var person: PersonState = _person(_control)
	_run(1)
	_people.step(_state, 0.0, 1.0)
	var figure: PersonFigure = _people.figure_of(person.id)
	_camera.target = figure.shown
	_camera.zoom_by(0.8)
	var chest: Vector2 = _camera.unproject_position(figure.shown + Vector3(0.0, 0.9, 0.0))
	assert_str(String(_people.person_at(chest))).is_equal(String(person.id))
	assert_str(String(_people.person_at(chest + Vector2(300.0, 0.0)))).is_equal("")


func test_sixty_people_are_cheap_to_step() -> void:
	for index: int in 60:
		_person(_control)
	_run(1)
	_people.step(_state, 0.0, 1.0)
	var start: int = Time.get_ticks_usec()
	for frame: int in 100:
		_people.step(_state, 0.016, 1.0)
	var per_frame: float = (Time.get_ticks_usec() - start) / 100.0
	assert_int(_people.shown_count()).is_equal(_expected(1))
	assert_float(per_frame).is_less(2000.0)


func test_people_resting_in_quarters_sit_on_its_bunks_and_benches() -> void:
	var quarters: RoomState = _upper_quarters
	assert_object(quarters).is_not_null()
	_dressing.setup(_state.base, _state.room_defs, 2)
	_people.show_level(2)
	var seats: Array[Dictionary] = _dressing.rest_spots(quarters)
	assert_int(seats.size()).is_greater(0)
	var resters: Array[PersonState] = [_person(), _person()]
	_run(240)
	_people.step(_state, 0.0, 1.0)
	for person: PersonState in resters:
		assert_object(ShiftRules.room_at(_state, person)).is_equal(quarters)
	var positions: Array[Vector3] = []
	for seat: Dictionary in seats:
		positions.append(seat["position"])
	for person: PersonState in resters:
		var figure: PersonFigure = _people.figure_of(person.id)
		assert_object(figure.stand).is_not_null()
		assert_str(figure.stand.pose).is_equal(PeopleSpots.SIT)
		assert_bool(positions.has(figure.stand.position)).is_true()
