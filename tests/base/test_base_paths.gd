## Walking paths over fixed layouts: through corridors, never through walls, between levels
## by a lift, none when cut off.
## Bible: docs/content/interface-pass.md section 5 (Staff walk)
extends GdUnitTestSuite

var _defs: Dictionary = {}


func before_test() -> void:
	for id: StringName in [&"room_corridor", &"room_lift", &"room_quarters", &"room_research_lab"]:
		_defs[id] = Registry.get_def(id)


func _base(rooms: Array) -> BaseState:
	var base := BaseState.new()
	base.grid_size = Vector2i(30, 20)
	base.level_count = 2
	for entry: Array in rooms:
		var def_id: StringName = entry[0]
		var level: int = entry[1]
		var origin: Vector2i = entry[2]
		var room: RoomState = base.add_room(def_id, level, origin)
		room.build_ticks_left = 0
	RoomDoors.assign_placed(base, _defs, base.rooms)
	return base


func test_two_rooms_side_by_side_connect_only_through_the_corridor() -> void:
	var lab: Vector2i = (Registry.get_def(&"room_research_lab") as RoomDef).size_cells
	var quarters: Vector2i = (Registry.get_def(&"room_quarters") as RoomDef).size_cells
	var row: int = maxi(lab.y, quarters.y)
	var from := Vector3i(0, row - lab.y, 1)
	var to := Vector3i(lab.x, row - quarters.y, 1)
	var rooms: Array = [
		[&"room_research_lab", 1, Vector2i(from.x, from.y)],
		[&"room_quarters", 1, Vector2i(to.x, to.y)],
	]
	var base: BaseState = _base(rooms)
	assert_int(BasePaths.find(base, from, to, _defs).size()).is_equal(0)
	for x: int in range(0, lab.x + quarters.x):
		base.add_room(&"room_corridor", 1, Vector2i(x, row)).build_ticks_left = 0
	RoomDoors.assign_placed(base, _defs, base.rooms)
	var path: PackedVector3Array = BasePaths.find(base, from, to, _defs)
	assert_int(path.size()).is_greater(0)
	var used_corridor: bool = false
	for point: Vector3 in path:
		if is_equal_approx(point.y, row + 0.5):
			used_corridor = true
	assert_bool(used_corridor).is_true()


func test_levels_join_through_the_lift_shaft() -> void:
	var rooms: Array = [
		[&"room_corridor", 1, Vector2i(0, 0)],
		[&"room_lift", 1, Vector2i(1, 0)],
		[&"room_lift", 2, Vector2i(1, 0)],
		[&"room_corridor", 2, Vector2i(2, 0)],
	]
	var base: BaseState = _base(rooms)
	var path: PackedVector3Array = BasePaths.find(base, Vector3i(0, 0, 1), Vector3i(2, 0, 2), _defs)
	assert_int(path.size()).is_greater(0)
	assert_float(path[0].z).is_equal(1.0)
	assert_float(path[path.size() - 1].z).is_equal(2.0)


func test_unbuilt_rooms_and_missing_cells_give_no_path() -> void:
	var base: BaseState = _base([[&"room_corridor", 1, Vector2i(0, 0)]])
	var site: RoomState = base.add_room(&"room_corridor", 1, Vector2i(1, 0))
	site.build_ticks_left = 50
	base.add_room(&"room_corridor", 1, Vector2i(2, 0)).build_ticks_left = 0
	assert_int(BasePaths.find(base, Vector3i(0, 0, 1), Vector3i(2, 0, 1), _defs).size()).is_equal(0)
	assert_int(BasePaths.find(base, Vector3i(9, 9, 1), Vector3i(0, 0, 1), _defs).size()).is_equal(0)


func test_walker_moves_stops_while_paused_and_snaps() -> void:
	var walker := TokenWalker.new()
	var token := StaffToken.new()
	token.person_id = &"p"
	token.position = Vector2(12, 12)
	token.home = Vector2(12 + 24 * 4, 12)
	var path := PackedVector3Array(
		[Vector3(0.5, 0.5, 1), Vector3(2.5, 0.5, 1), Vector3(4.5, 0.5, 1)]
	)
	walker.walk(token, path)
	var tokens: Dictionary[StringName, StaffToken] = {&"p": token}
	assert_bool(walker.step(tokens, 0.5, 1, true)).is_false()
	assert_object(token.position).is_equal(Vector2(12, 12))
	walker.step(tokens, 0.5, 1, false)
	assert_float(token.position.x).is_greater(12.0)
	assert_bool(walker.is_moving(&"p")).is_true()
	walker.snap_all([token])
	assert_object(token.position).is_equal(token.home)
	assert_bool(walker.is_moving(&"p")).is_false()


func test_no_path_fades_out_and_in_at_home() -> void:
	var walker := TokenWalker.new()
	var token := StaffToken.new()
	token.person_id = &"p"
	token.home = Vector2(100, 100)
	walker.walk(token, PackedVector3Array())
	var tokens: Dictionary[StringName, StaffToken] = {&"p": token}
	walker.step(tokens, TokenWalker.FADE_SECONDS * 0.5, 1, false)
	assert_float(walker.alpha_of(&"p")).is_less(1.0)
	walker.step(tokens, TokenWalker.FADE_SECONDS, 1, false)
	assert_object(token.position).is_equal(token.home)
	walker.step(tokens, TokenWalker.FADE_SECONDS, 1, false)
	assert_bool(walker.is_moving(&"p")).is_false()


func _row(length: int) -> BaseState:
	var rooms: Array = []
	for x: int in length:
		rooms.append([&"room_corridor", 1, Vector2i(x, 0)])
	return _base(rooms)


func _door(base: BaseState, x: int, mode: DoorState.Mode) -> void:
	var door := DoorState.new()
	door.cell = Vector2i(x, 0)
	door.mode = mode
	base.doors.append(door)


func test_sealed_doors_block_and_open_doors_do_not() -> void:
	var base: BaseState = _row(6)
	var from := Vector3i(0, 0, 1)
	var to := Vector3i(5, 0, 1)
	_door(base, 2, DoorState.Mode.OPEN)
	assert_int(BasePaths.walking_distance(base, from, to, _defs)).is_equal(5)
	_door(base, 4, DoorState.Mode.SEALED)
	assert_int(BasePaths.find(base, from, to, _defs).size()).is_equal(0)
	assert_int(BasePaths.walking_distance(base, from, to, _defs)).is_equal(-1)
	assert_int(BasePaths.find(base, from, to, _defs, true).size()).is_equal(6)
	assert_str(str(BasePaths.first_sealed_door(base, from, to, _defs))).is_equal(
		str(Vector3i(4, 0, 1))
	)
	base.doors[1].mode = DoorState.Mode.OPEN
	assert_str(str(BasePaths.first_sealed_door(base, from, to, _defs))).is_equal(
		str(BasePaths.NO_DOOR)
	)


func test_damaged_rooms_can_be_walked_through() -> void:
	var base: BaseState = _row(4)
	base.rooms[2].damaged = true
	(
		assert_int(BasePaths.walking_distance(base, Vector3i(0, 0, 1), Vector3i(3, 0, 1), _defs))
		. is_equal(3)
	)


func test_results_are_deterministic_and_fast() -> void:
	var rooms: Array = []
	for level: int in [1, 2]:
		for x: int in 30:
			for y: int in [0, 5, 10]:
				rooms.append([&"room_corridor", level, Vector2i(x, y)])
		for y: int in 11:
			if not [0, 5, 10].has(y):
				rooms.append([&"room_corridor", level, Vector2i(0, y)])
	rooms.append([&"room_lift", 1, Vector2i(29, 1)])
	var base: BaseState = _base(rooms)
	var first: PackedVector3Array = BasePaths.find(
		base, Vector3i(29, 10, 1), Vector3i(29, 0, 2), _defs
	)
	var started: int = Time.get_ticks_usec()
	for index: int in 100:
		(
			assert_bool(
				(
					BasePaths.find(base, Vector3i(29, 10, 1), Vector3i(29, 10, 2), _defs)
					== PackedVector3Array()
				)
			)
			. is_true()
		)
		(
			assert_bool(
				BasePaths.find(base, Vector3i(29, 10, 1), Vector3i(29, 0, 2), _defs) == first
			)
			. is_true()
		)
	assert_int(Time.get_ticks_usec() - started).is_less(2_000_000)
