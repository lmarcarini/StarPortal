## Room doors (M16-02): the placing rule, the commands, saving and loading, and BasePaths.
## Bible: docs/content/base-3d.md sections 5 and 9
extends GdUnitTestSuite

const LAB := &"room_research_lab"


func _quarters(game: GameState) -> RoomState:
	for room: RoomState in game.base.rooms:
		if room.def_id == &"room_quarters":
			return room
	return null


func _find(game: GameState, def_id: StringName, level: int) -> RoomState:
	for room: RoomState in game.base.rooms:
		if room.def_id == def_id and room.level == level:
			return room
	return null


func test_starting_rooms_get_one_door_on_the_first_edge() -> void:
	var game := ConstructionFixture.grown()
	var gate: RoomState = _find(game, &"room_gate", 1)
	assert_int(gate.doors.size()).is_equal(1)
	assert_object(gate.doors[0].cell).is_equal(Vector2i(14, 9))
	assert_int(gate.doors[0].side).is_equal(2)
	var quarters: RoomState = _quarters(game)
	assert_int(quarters.doors.size()).is_equal(1)
	for room: RoomState in game.base.rooms:
		if room.def_id == &"room_corridor":
			assert_int(room.doors.size()).is_equal(0)


func test_placing_a_room_next_to_a_hall_gives_exactly_one_door() -> void:
	var game := ConstructionFixture.grown()
	var result := ConstructionFixture.run(game, PlaceRoomCommand.create(LAB, 2, Vector2i(20, 16)))
	assert_bool(result.is_ok).is_true()
	var room: RoomState = game.base.rooms[-1]
	assert_int(room.doors.size()).is_equal(1)
	# Spine is row 15, the lab covers rows 16-18: the first cell in row order is (20, 16), UP.
	assert_object(room.doors[0].cell).is_equal(Vector2i(20, 16))
	assert_int(room.doors[0].side).is_equal(3)
	assert_bool(ConstructionFixture.event_names(game).has(&"room_doors_changed")).is_true()


func test_a_room_beside_no_hall_has_no_door_until_a_corridor_comes() -> void:
	var game := ConstructionFixture.grown()
	var defs: Dictionary = game.room_defs
	var room: RoomState = game.base.add_room(LAB, 2, Vector2i(20, 2))
	RoomDoors.assign_placed(game.base, defs, [room])
	assert_bool(RoomDoors.has_no_way_in(room)).is_true()
	var run: Array[Vector2i] = [Vector2i(20, 6), Vector2i(21, 6)]
	game.budget.funds_k = 5000
	# The lab spans rows 2-4, so a corridor on row 5 touches it.
	run = [Vector2i(20, 5), Vector2i(21, 5)]
	var painted := ConstructionFixture.run(game, PaintCorridorCommand.create(2, run))
	assert_bool(painted.is_ok).is_true()
	assert_int(room.doors.size()).is_equal(1)
	assert_object(room.doors[0].cell).is_equal(Vector2i(20, 4))
	assert_int(room.doors[0].side).is_equal(2)


func test_a_hall_does_not_add_a_door_to_a_room_that_already_has_one() -> void:
	var game := ConstructionFixture.grown()
	var quarters: RoomState = _quarters(game)
	var before: int = quarters.doors.size()
	ConstructionFixture.run(game, PaintCorridorCommand.create(2, [Vector2i(11, 13)]))
	assert_int(quarters.doors.size()).is_equal(before)


func test_add_and_remove_commands() -> void:
	var game := ConstructionFixture.grown()
	var quarters: RoomState = _quarters(game)
	var door: RoomDoorState = quarters.doors[0]
	var base_cell := Vector2i(13, 13)
	var up_hall_side: int = 3
	# Quarters at (12, 13) is 3x2: row 14 is its bottom, row 15 the spine below it.
	assert_str(_code(game, AddRoomDoorCommand.create(quarters.id, door.cell, door.side))).is_equal(
		"door_exists"
	)
	assert_str(_code(game, AddRoomDoorCommand.create(quarters.id, base_cell, 1))).is_equal(
		"not_a_hall_edge"
	)
	assert_str(_code(game, AddRoomDoorCommand.create(quarters.id, Vector2i(0, 0), 2))).is_equal(
		"not_room_cell"
	)
	assert_str(_code(game, AddRoomDoorCommand.create(&"nope", base_cell, 2))).is_equal(
		"no_such_room"
	)
	assert_str(_code(game, AddRoomDoorCommand.create(quarters.id, base_cell, 9))).is_equal(
		"bad_side"
	)
	var corridor: RoomState = _find(game, &"room_corridor", 2)
	assert_str(_code(game, AddRoomDoorCommand.create(corridor.id, corridor.origin, 2))).is_equal(
		"hall_has_no_doors"
	)
	var added := ConstructionFixture.run(
		game, AddRoomDoorCommand.create(quarters.id, Vector2i(14, 14), 2)
	)
	assert_bool(added.is_ok).is_true()
	assert_int(quarters.doors.size()).is_equal(2)
	assert_int(up_hall_side).is_equal(3)
	assert_str(_code(game, RemoveRoomDoorCommand.create(quarters.id, base_cell, 1))).is_equal(
		"no_door"
	)
	for item: RoomDoorState in quarters.doors.duplicate():
		var removed := ConstructionFixture.run(
			game, RemoveRoomDoorCommand.create(quarters.id, item.cell, item.side)
		)
		assert_bool(removed.is_ok).is_true()
	assert_bool(RoomDoors.has_no_way_in(quarters)).is_true()


## A door moves to a free hall edge of its room and keeps its kind; a taken or bad edge, or
## no door at the start, is refused (playtest 2026-12-09).
func test_move_command() -> void:
	var game := ConstructionFixture.grown()
	var quarters: RoomState = _quarters(game)
	var door: RoomDoorState = quarters.doors[0]
	door.kind = RoomDoorState.Kind.BLAST
	var from := Vector3i(door.cell.x, door.cell.y, door.side)
	var to := Vector3i(14, 14, 2)
	var bad := Vector3i(13, 13, 1)
	assert_str(_code(game, MoveRoomDoorCommand.create(quarters.id, from, bad))).is_equal(
		"not_a_hall_edge"
	)
	assert_str(_code(game, MoveRoomDoorCommand.create(quarters.id, bad, to))).is_equal("no_door")
	assert_str(_code(game, MoveRoomDoorCommand.create(quarters.id, from, from))).is_equal(
		"door_exists"
	)
	var moved := ConstructionFixture.run(game, MoveRoomDoorCommand.create(quarters.id, from, to))
	assert_bool(moved.is_ok).is_true()
	assert_int(quarters.doors.size()).is_equal(1)
	assert_object(quarters.doors[0]).is_same(door)
	assert_object(door.cell).is_equal(Vector2i(14, 14))
	assert_int(door.side).is_equal(2)
	assert_int(door.kind).is_equal(RoomDoorState.Kind.BLAST)


func _code(game: GameState, command: Command) -> StringName:
	return command.validate(game).error_code


func test_paths_cross_a_room_edge_only_through_a_door() -> void:
	var game := ConstructionFixture.grown()
	var quarters: RoomState = _quarters(game)
	var door: RoomDoorState = quarters.doors[0]
	var inside := Vector3i(door.cell.x, door.cell.y, 2)
	var hall := Vector3i(door.outside().x, door.outside().y, 2)
	var far := Vector3i(20, 15, 2)
	assert_int(BasePaths.find(game.base, inside, far, game.room_defs).size()).is_greater(0)
	quarters.doors.clear()
	assert_int(BasePaths.find(game.base, inside, far, game.room_defs).size()).is_equal(0)
	assert_int(BasePaths.find(game.base, hall, inside, game.room_defs).size()).is_equal(0)
	quarters.doors.append(door)
	assert_int(BasePaths.find(game.base, hall, inside, game.room_defs).size()).is_greater(0)


func test_a_sealed_blast_room_door_blocks_unless_doors_are_ignored() -> void:
	var game := ConstructionFixture.grown()
	var quarters: RoomState = _quarters(game)
	var door: RoomDoorState = quarters.doors[0]
	var inside := Vector3i(door.cell.x, door.cell.y, 2)
	var far := Vector3i(20, 15, 2)
	door.kind = RoomDoorState.Kind.BLAST
	door.mode = RoomDoorState.Mode.SEALED
	assert_int(BasePaths.find(game.base, inside, far, game.room_defs).size()).is_equal(0)
	assert_int(BasePaths.find(game.base, inside, far, game.room_defs, true).size()).is_greater(0)
	door.mode = RoomDoorState.Mode.OPEN
	assert_int(BasePaths.find(game.base, inside, far, game.room_defs).size()).is_greater(0)


func test_doors_round_trip_and_validate() -> void:
	var game := ConstructionFixture.grown()
	var quarters: RoomState = _quarters(game)
	quarters.doors[0].kind = RoomDoorState.Kind.BLAST
	quarters.doors[0].mode = RoomDoorState.Mode.SEALED
	quarters.doors[0].paid_k = 50
	var data: Dictionary = quarters.to_dict()
	assert_array(RoomState.validate_dict(data)).is_empty()
	var round_trip: Dictionary = JSON.parse_string(JSON.stringify(data))
	var copy: RoomState = RoomState.from_dict(round_trip)
	assert_bool(copy.doors_pending).is_false()
	assert_int(copy.doors.size()).is_equal(1)
	assert_int(copy.doors[0].kind).is_equal(RoomDoorState.Kind.BLAST)
	assert_int(copy.doors[0].paid_k).is_equal(50)
	data["doors"] = [{"cell": [1, 1]}]
	assert_array(RoomState.validate_dict(data)).is_not_empty()
	data["doors"] = [{"cell": [1, 1], "side": 4, "kind": "plain", "mode": "open"}]
	assert_array(RoomState.validate_dict(data)).is_not_empty()


func test_rooms_saved_without_doors_get_them_once_after_load() -> void:
	var game := ConstructionFixture.grown()
	var data: Dictionary = game.base.to_dict()
	var expected: Dictionary = {}
	for room_data: Dictionary in data["rooms"]:
		var saved: Array = room_data["doors"]
		expected[room_data["id"]] = saved.size()
		room_data.erase("doors")
	assert_array(BaseState.validate_dict(data)).is_empty()
	var loaded: BaseState = BaseState.from_dict(data)
	for room: RoomState in loaded.rooms:
		assert_bool(room.doors_pending).is_true()
		assert_int(room.doors.size()).is_equal(0)
	RoomDoors.settle_loaded(loaded, game.room_defs)
	for room: RoomState in loaded.rooms:
		assert_bool(room.doors_pending).is_false()
		assert_int(room.doors.size()).is_equal(expected[String(room.id)])
	# A second pass changes nothing, even for rooms with no hall beside them.
	RoomDoors.settle_loaded(loaded, game.room_defs)
	var again: BaseState = BaseState.from_dict(loaded.to_dict())
	for index: int in loaded.rooms.size():
		assert_int(again.rooms[index].doors.size()).is_equal(loaded.rooms[index].doors.size())
