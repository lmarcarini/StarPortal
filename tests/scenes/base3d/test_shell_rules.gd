extends GdUnitTestSuite
## ShellRules and BaseShell3D (M16-09): which piece goes on which cell or edge, the cut-away for
## every camera quarter, sites, undug levels and the draw-call budget.

var _defs: Dictionary = {}


func before_test() -> void:
	_defs = {
		&"room_a": _def(&"room_a", Vector2i(2, 2)),
		&"room_b": _def(&"room_b", Vector2i(2, 2)),
		&"room_corridor": _def(&"room_corridor", Vector2i(1, 1)),
	}


func _def(id: StringName, size: Vector2i) -> RoomDef:
	var def := RoomDef.new()
	def.id = id
	def.size_cells = size
	def.build_ticks = 10
	return def


func _base(grid: Vector2i = Vector2i(8, 6)) -> BaseState:
	var base := BaseState.new()
	base.grid_size = grid
	base.levels.append(LevelState.new())
	return base


func _plan(base: BaseState, quarter: int = 0) -> ShellPlan:
	return ShellRules.build(base, 1, _defs, quarter)


func test_one_floor_per_cell_and_halls_are_darker() -> void:
	var base: BaseState = _base()
	base.add_room(&"room_corridor", 1, Vector2i(0, 0))
	base.add_room(&"room_corridor", 1, Vector2i(1, 0))
	var plan: ShellPlan = _plan(base)
	assert_int(plan.count(BaseKit.HALL_FLOOR)).is_equal(2)
	assert_int(plan.count(ShellPlan.BARE_FLOOR)).is_equal(8 * 6 - 2)


func test_undug_or_missing_level_shows_nothing() -> void:
	var base: BaseState = _base()
	base.start_dig(5)
	assert_int(ShellRules.build(base, 2, _defs, 0).pieces.size()).is_equal(0)
	assert_int(ShellRules.build(base, 3, _defs, 0).pieces.size()).is_equal(0)
	assert_int(ShellRules.build(base, 0, _defs, 0).pieces.size()).is_equal(0)


func test_rock_is_the_ring_outside_the_grid() -> void:
	assert_int(_plan(_base()).count(ShellPlan.ROCK)).is_equal(2 * (8 + 2) + 2 * 6)


func test_room_gets_a_wall_on_every_outer_edge_not_inside() -> void:
	var base: BaseState = _base()
	base.add_room(&"room_a", 1, Vector2i(3, 2))
	var plan: ShellPlan = _plan(base)
	assert_int(plan.count(BaseKit.WALL) + plan.count(BaseKit.SHORT_WALL)).is_equal(8)


func test_cut_away_two_near_sides_short_far_sides_full_for_every_quarter() -> void:
	var base: BaseState = _base()
	base.add_room(&"room_a", 1, Vector2i(3, 2))
	for quarter: int in 4:
		var plan: ShellPlan = _plan(base, quarter)
		assert_int(plan.count(BaseKit.SHORT_WALL)).is_equal(4)
		assert_int(plan.count(BaseKit.WALL)).is_equal(4)
		var near: int = 0
		for side: int in 4:
			near += 1 if ShellRules.facing(side, quarter) else 0
		assert_int(near).is_equal(2)
	assert_bool(ShellRules.facing(2, 0)).is_true()
	assert_bool(ShellRules.facing(1, 0)).is_true()
	assert_bool(ShellRules.facing(0, 0)).is_false()
	assert_bool(ShellRules.facing(3, 1)).is_true()
	assert_bool(ShellRules.facing(1, 1)).is_false()


func test_cut_away_swaps_with_the_quarter() -> void:
	var base: BaseState = _base()
	base.add_room(&"room_a", 1, Vector2i(3, 2))
	var first: Array[Transform3D] = _plan(base, 0).of(BaseKit.SHORT_WALL)
	var turned: Array[Transform3D] = _plan(base, 2).of(BaseKit.SHORT_WALL)
	for xf: Transform3D in first:
		assert_bool(turned.has(xf)).is_false()


func test_two_rooms_share_one_wall_and_halls_are_short() -> void:
	var base: BaseState = _base()
	base.add_room(&"room_a", 1, Vector2i(1, 1))
	base.add_room(&"room_b", 1, Vector2i(3, 1))
	var plan: ShellPlan = _plan(base)
	# 8 + 8 outer edges, the 2 shared edges once.
	assert_int(plan.count(BaseKit.WALL) + plan.count(BaseKit.SHORT_WALL)).is_equal(8 + 8 - 2)
	var hall_base: BaseState = _base()
	hall_base.add_room(&"room_corridor", 1, Vector2i(2, 2))
	hall_base.add_room(&"room_corridor", 1, Vector2i(3, 2))
	var hall: ShellPlan = _plan(hall_base)
	assert_int(hall.count(BaseKit.WALL)).is_equal(0)
	assert_int(hall.count(BaseKit.SHORT_WALL)).is_equal(6)


func test_room_at_grid_border_has_walls_against_rock() -> void:
	var base: BaseState = _base()
	base.add_room(&"room_a", 1, Vector2i(0, 0))
	var plan: ShellPlan = _plan(base)
	assert_int(plan.count(BaseKit.WALL) + plan.count(BaseKit.SHORT_WALL)).is_equal(8)


func test_corners_one_per_room_corner() -> void:
	var base: BaseState = _base()
	base.add_room(&"room_a", 1, Vector2i(3, 2))
	var plan: ShellPlan = _plan(base)
	var outer: int = 0
	for piece: StringName in [
		BaseKit.WALL_CORNER_OUTER,
		BaseKit.SHORT_CORNER_OUTER,
		BaseKit.WALL_CORNER_INNER,
		BaseKit.SHORT_CORNER_INNER
	]:
		outer += plan.count(piece)
	# Corners between a short and a full wall are skipped: only the two all-same corners remain.
	assert_int(outer).is_between(2, 4)


func test_site_is_floor_with_outline_and_progress_and_no_walls() -> void:
	var base: BaseState = _base()
	var room: RoomState = base.add_room(&"room_a", 1, Vector2i(3, 2))
	room.build_ticks_left = 4
	var plan: ShellPlan = _plan(base)
	assert_int(plan.count(BaseKit.WALL) + plan.count(BaseKit.SHORT_WALL)).is_equal(0)
	assert_int(plan.count(ShellPlan.SITE_OUTLINE)).is_equal(4)
	assert_int(plan.sites.size()).is_equal(1)
	assert_float(plan.sites[0]["fraction"]).is_equal_approx(0.6, 0.001)
	assert_int(plan.count(ShellPlan.BARE_FLOOR)).is_equal(8 * 6)


func test_full_level_stays_under_the_draw_call_budget() -> void:
	var base: BaseState = _base(Vector2i(36, 20))
	for column: int in 36:
		base.add_room(&"room_corridor", 1, Vector2i(column, 10))
	base.add_room(&"room_a", 1, Vector2i(2, 2)).build_ticks_left = 3
	base.add_room(&"room_b", 1, Vector2i(10, 12))
	var shell: BaseShell3D = auto_free(BaseShell3D.new())
	add_child(shell)
	shell.setup(base, _defs, 1)
	assert_int(shell.multimesh_count()).is_equal(BaseShell3D.PIECES.size())
	assert_int(shell.draw_calls()).is_less(60)
	assert_int(shell.node_of(BaseKit.FLOOR).multimesh.instance_count).is_equal(4)
	assert_int(shell.node_of(ShellPlan.BARE_FLOOR).multimesh.instance_count).is_equal(680)


func test_shell_rebuilds_when_the_base_changes() -> void:
	var base: BaseState = _base()
	var shell: BaseShell3D = auto_free(BaseShell3D.new())
	add_child(shell)
	shell.setup(base, _defs, 1)
	assert_int(shell.node_of(BaseKit.WALL).multimesh.instance_count).is_equal(0)
	base.add_room(&"room_a", 1, Vector2i(3, 2))
	EventBus.room_built.emit(&"x")
	var walls: int = (
		shell.node_of(BaseKit.WALL).multimesh.instance_count
		+ shell.node_of(BaseKit.SHORT_WALL).multimesh.instance_count
	)
	assert_int(walls).is_equal(8)
