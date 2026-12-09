extends GdUnitTestSuite
## Doors, bulkheads, lifts, stairs and trays in the 3D shell (M16-11).

var _defs: Dictionary = {}


func before_test() -> void:
	_defs = {
		&"room_a": _def(&"room_a", Vector2i(2, 2)),
		&"room_corridor": _def(&"room_corridor", Vector2i(1, 1)),
		&"room_lift": _def(&"room_lift", Vector2i(2, 2)),
		&"room_stairs": _def(&"room_stairs", Vector2i(2, 1)),
	}


func _def(id: StringName, size: Vector2i) -> RoomDef:
	var def := RoomDef.new()
	def.id = id
	def.size_cells = size
	def.build_ticks = 10
	return def


func _base() -> BaseState:
	var base := BaseState.new()
	base.grid_size = Vector2i(10, 8)
	base.levels.append(LevelState.new())
	return base


## A room at (3, 2) (2x2) with a corridor row on y = 4 under it; doors added by the tests.
func _with_room(base: BaseState) -> RoomState:
	for x: int in range(1, 8):
		base.add_room(&"room_corridor", 1, Vector2i(x, 4))
	return base.add_room(&"room_a", 1, Vector2i(3, 2))


func _plan(base: BaseState) -> ShellPlan:
	return ShellRules.build(base, 1, _defs, 0)


func _walls_at(plan: ShellPlan, cell: Vector2i, side: int) -> int:
	var at: Vector3 = BaseKit.wall_transform(cell, side).origin
	var count: int = 0
	for piece: StringName in [BaseKit.WALL, BaseKit.SHORT_WALL]:
		for xf: Transform3D in plan.of(piece):
			if (
				xf.origin.is_equal_approx(at)
				and xf.basis.is_equal_approx(BaseKit.wall_transform(cell, side).basis)
			):
				count += 1
	return count


func test_side_mapping_matches_the_steps() -> void:
	var expected: Array[int] = [1, 3, 2, 0]
	for side: int in 4:
		assert_int(ShellDoors.kit_side(side)).is_equal(expected[side])
	# The kit side points the same way as the door's step.
	var kit_dirs: Array[Vector2i] = [
		Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)
	]
	for side: int in 4:
		assert_that(kit_dirs[ShellDoors.kit_side(side)]).is_equal(RoomDoorState.STEPS[side])


func test_each_room_door_has_one_frame_and_no_wall() -> void:
	var base: BaseState = _base()
	var room: RoomState = _with_room(base)
	room.doors.append(RoomDoorState.create(Vector2i(3, 3), 2))
	room.doors.append(RoomDoorState.create(Vector2i(4, 3), 2))
	var plan: ShellPlan = _plan(base)
	assert_int(plan.count(BaseKit.DOOR_FRAME)).is_equal(2)
	assert_int(plan.doors.size()).is_equal(2)
	assert_int(_walls_at(plan, Vector2i(3, 3), 2)).is_equal(0)
	assert_int(_walls_at(plan, Vector2i(4, 3), 2)).is_equal(0)
	# The edge between the two doors still has its wall elsewhere, e.g. the room's west side.
	assert_int(_walls_at(plan, Vector2i(3, 3), 3)).is_equal(1)
	var frame: Vector3 = BaseKit.door_transform(Vector2i(3, 3), 2).origin
	assert_vector(plan.of(BaseKit.DOOR_FRAME)[0].origin).is_equal_approx(frame, Vector3.ONE * 0.01)


func test_no_door_no_frame_and_the_wall_stays() -> void:
	var base: BaseState = _base()
	_with_room(base)
	var plan: ShellPlan = _plan(base)
	assert_int(plan.count(BaseKit.DOOR_FRAME) + plan.count(BaseKit.DOOR_FRAME_BLAST)).is_equal(0)
	assert_int(_walls_at(plan, Vector2i(3, 3), 2)).is_equal(1)


func test_blast_open_sealed_and_unbuilt_pick_the_right_piece() -> void:
	var base: BaseState = _base()
	var room: RoomState = _with_room(base)
	var open_blast: RoomDoorState = RoomDoorState.create(Vector2i(3, 3), 2)
	open_blast.kind = RoomDoorState.Kind.BLAST
	var sealed: RoomDoorState = RoomDoorState.create(Vector2i(4, 3), 2)
	sealed.kind = RoomDoorState.Kind.BLAST
	sealed.mode = RoomDoorState.Mode.SEALED
	room.doors.append(open_blast)
	room.doors.append(sealed)
	var plan: ShellPlan = _plan(base)
	assert_int(plan.count(BaseKit.DOOR_FRAME_BLAST)).is_equal(2)
	assert_int(plan.count(ShellPlan.DOOR_SLAB)).is_equal(1)
	sealed.build_ticks_left = 3
	plan = _plan(base)
	assert_int(plan.count(BaseKit.DOOR_FRAME_BLAST)).is_equal(1)
	assert_int(plan.count(BaseKit.DOOR_FRAME)).is_equal(1)
	assert_int(plan.count(ShellPlan.DOOR_SLAB)).is_equal(0)


func test_bulkhead_frames_the_corridor_cell_and_slab_when_sealed() -> void:
	var base: BaseState = _base()
	_with_room(base)
	var door := DoorState.new()
	door.cell = Vector2i(5, 4)
	base.doors.append(door)
	var plan: ShellPlan = _plan(base)
	assert_int(plan.count(BaseKit.DOOR_FRAME_BLAST)).is_equal(1)
	assert_int(plan.count(ShellPlan.DOOR_SLAB)).is_equal(0)
	var at: Vector3 = plan.of(BaseKit.DOOR_FRAME_BLAST)[0].origin
	assert_vector(at).is_equal_approx(BaseKit.cell_center(Vector2i(5, 4)), Vector3.ONE * 0.01)
	door.mode = DoorState.Mode.SEALED
	assert_int(_plan(base).count(ShellPlan.DOOR_SLAB)).is_equal(1)
	door.level = 2
	assert_int(_plan(base).count(BaseKit.DOOR_FRAME_BLAST)).is_equal(0)


func test_corridors_get_trays_and_lifts_and_stairs_their_pieces() -> void:
	var base: BaseState = _base()
	_with_room(base)
	var plan: ShellPlan = _plan(base)
	assert_int(plan.count(ShellPlan.CABLE_TRAY)).is_greater(0)
	base.add_room(&"room_lift", 1, Vector2i(7, 0))
	base.add_room(&"room_stairs", 1, Vector2i(0, 6))
	plan = _plan(base)
	assert_int(plan.count(ShellPlan.LIFT_POST)).is_equal(4)
	assert_int(plan.count(ShellPlan.LIFT_PLATFORM)).is_equal(1)
	assert_int(plan.count(BaseKit.STAIRS)).is_equal(2)
	assert_int(plan.count(ShellPlan.STAIR_LANDING)).is_equal(1)


func test_floors_are_room_tile_hall_grating_and_bare_concrete() -> void:
	var base: BaseState = _base()
	_with_room(base)
	var plan: ShellPlan = _plan(base)
	assert_int(plan.count(BaseKit.FLOOR)).is_equal(4)
	assert_int(plan.count(BaseKit.HALL_FLOOR)).is_equal(7)
	assert_int(plan.count(ShellPlan.BARE_FLOOR)).is_equal(80 - 11)


func test_shell_rebuilds_on_door_events() -> void:
	var base: BaseState = _base()
	var room: RoomState = _with_room(base)
	var shell: BaseShell3D = auto_free(BaseShell3D.new())
	add_child(shell)
	shell.setup(base, _defs, 1)
	assert_int(shell.node_of(BaseKit.DOOR_FRAME).multimesh.instance_count).is_equal(0)
	room.doors.append(RoomDoorState.create(Vector2i(3, 3), 2))
	EventBus.room_doors_changed.emit(room.id)
	assert_int(shell.node_of(BaseKit.DOOR_FRAME).multimesh.instance_count).is_equal(1)
	var door := DoorState.new()
	door.cell = Vector2i(5, 4)
	base.doors.append(door)
	EventBus.door_changed.emit(1, door.cell)
	assert_int(shell.node_of(BaseKit.DOOR_FRAME_BLAST).multimesh.instance_count).is_equal(1)
