## Room doors on the plan (M16-03): the DOOR card and its tool, the NO WAY IN lamp, and the
## room panel's door rows (upgrade, seal, open).
## Bible: docs/content/base-3d.md section 5
extends GdUnitTestSuite

const VIEW_SCENE: String = "res://src/ui/views/base/base_view.tscn"

var _root: Control = null
var _view: BaseView = null
var _simulation: Simulation = null


func before_test() -> void:
	TranslationServer.set_locale("en")
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_simulation = GameSetup.build_new(ClassicStart.new_game(1, defs.balance), defs).value
	UnlockFixture.defence_plans(_simulation.state)
	_root = Control.new()
	_root.size = Vector2(1280, 640)
	_view = (load(VIEW_SCENE) as PackedScene).instantiate() as BaseView
	_root.add_child(_view)
	scene_runner(_root)
	_view.setup(_simulation)


func after_test() -> void:
	if is_instance_valid(_root):
		_root.free()


func _room_with_door() -> RoomState:
	for room: RoomState in _simulation.state.base.rooms:
		if room.level == 1 and not room.doors.is_empty() and room.def_id != &"room_gate":
			return room
	return null


func test_the_palette_has_a_door_card_and_bulkhead_reads_bulkhead() -> void:
	var palette: BuildPalette = _view.get_build().get_palette()
	assert_object(palette.get_room_button(BuildPalette.ROOM_DOOR_ID)).is_not_null()
	assert_str(tr(&"BASE_DOOR_NAME")).is_equal("Bulkhead")
	assert_str(tr(&"SECURITY_DOOR_KEY")).is_equal("BULKHEAD")


func test_the_tool_removes_and_adds_a_door_on_the_hovered_edge() -> void:
	var build: BaseBuild = _view.get_build()
	var room: RoomState = _room_with_door()
	var door: RoomDoorState = room.doors[0]
	build.start_placing(BuildPalette.ROOM_DOOR_ID)
	var tool: RoomDoorTool = build.get_door_tool()
	assert_bool(tool.is_active()).is_true()
	var plan: BasePlan = build.get_plan()
	var cell: Rect2 = PlanTiles.rect_of(plan, Rect2i(door.cell, Vector2i.ONE), 0.0)
	var edge: Array[Vector2] = _edge_points(cell, door.side)
	var middle: Vector2 = (edge[0] + edge[1]) * 0.5
	tool.point_to(middle - (edge[1] - edge[0]).orthogonal().normalized() * 3.0)
	assert_object(tool.hover).is_equal(Vector3i(door.cell.x, door.cell.y, door.side))
	assert_bool(tool.hover_has_door).is_true()
	tool.confirm()
	# The first click selects the door (playtest 2026-12-09); a second one on it removes it.
	assert_object(tool.selected).is_equal(tool.hover)
	assert_bool(room.doors.has(door)).is_true()
	tool.confirm()
	assert_bool(room.doors.has(door)).is_false()
	assert_bool(RoomDoors.has_no_way_in(room)).is_true()
	tool.point_to(middle)
	assert_bool(tool.hover_has_door).is_false()
	tool.confirm()
	assert_int(room.doors.size()).is_equal(1)
	tool.stop(true)
	assert_bool(tool.is_active()).is_false()


## A selected door moves to a free edge of its room clicked next, keeping what it is.
func test_a_selected_door_moves_to_a_free_edge_of_its_room() -> void:
	var build: BaseBuild = _view.get_build()
	var room: RoomState = _room_with_door()
	var door: RoomDoorState = room.doors[0]
	var free: Vector3i = _free_edge(room)
	assert_object(free).is_not_equal(RoomDoorTool.NO_EDGE)
	build.start_placing(BuildPalette.ROOM_DOOR_ID)
	var tool: RoomDoorTool = build.get_door_tool()
	tool.point_to(_edge_middle(build.get_plan(), Vector2i(door.cell), door.side))
	tool.confirm()
	assert_object(tool.selected).is_equal(Vector3i(door.cell.x, door.cell.y, door.side))
	tool.point_to(_edge_middle(build.get_plan(), Vector2i(free.x, free.y), free.z))
	assert_object(tool.hover).is_equal(free)
	assert_object(tool.command()).is_instanceof(MoveRoomDoorCommand)
	tool.confirm()
	assert_int(room.doors.size()).is_equal(1)
	assert_object(room.doors[0]).is_same(door)
	assert_object(Vector3i(door.cell.x, door.cell.y, door.side)).is_equal(free)
	assert_object(tool.selected).is_equal(RoomDoorTool.NO_EDGE)


## Delete removes the selected door; Esc lets it go before putting the tool away.
func test_delete_removes_and_esc_lets_go() -> void:
	var build: BaseBuild = _view.get_build()
	var room: RoomState = _room_with_door()
	var door: RoomDoorState = room.doors[0]
	build.start_placing(BuildPalette.ROOM_DOOR_ID)
	var tool: RoomDoorTool = build.get_door_tool()
	tool.point_to(_edge_middle(build.get_plan(), Vector2i(door.cell), door.side))
	tool.confirm()
	tool.remove_selected()
	assert_bool(room.doors.has(door)).is_false()
	assert_object(tool.selected).is_equal(RoomDoorTool.NO_EDGE)


func _free_edge(room: RoomState) -> Vector3i:
	var state: GameState = _simulation.state
	var area: Rect2i = BaseRules.footprint(room, state.room_defs[room.def_id])
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			for side: int in 4:
				var error: StringName = RoomDoors.add_error(
					state.base, state.room_defs, room, Vector2i(x, y), side
				)
				if error.is_empty():
					return Vector3i(x, y, side)
	return RoomDoorTool.NO_EDGE


func _edge_middle(plan: BasePlan, cell: Vector2i, side: int) -> Vector2:
	var rect: Rect2 = PlanTiles.rect_of(plan, Rect2i(cell, Vector2i.ONE), 0.0)
	var edge: Array[Vector2] = _edge_points(rect, side)
	var middle: Vector2 = (edge[0] + edge[1]) * 0.5
	return middle - (edge[1] - edge[0]).orthogonal().normalized() * 3.0


func test_a_room_with_no_door_shows_the_lamp() -> void:
	var room: RoomState = _room_with_door()
	room.doors.clear()
	var def: RoomDef = _simulation.state.room_defs[room.def_id]
	var tile: PlanTile = PlanTile.of(room, def, _simulation.state, null)
	assert_bool(tile.no_way_in).is_true()
	assert_bool(RoomDoors.rooms_without_way_in(_simulation.state.base).has(room)).is_true()


func test_the_row_text_names_side_and_state() -> void:
	var door := RoomDoorState.create(Vector2i(3, 3), 2)
	assert_str(RoomDoorList.row_text(door, 1, 120)).is_equal("Door 1, south: open doorway")
	door.kind = RoomDoorState.Kind.BLAST
	door.mode = RoomDoorState.Mode.SEALED
	assert_str(RoomDoorList.row_text(door, 2, 120)).is_equal("Door 2, south: blast door, SEALED")


## UPGRADE stays hidden until the blast door is researched, then shows as an icon key; plating
## on a built blast door stays hidden until door plating is researched (playtest 2026-12-10).
func test_upgrade_and_plating_hidden_until_researched() -> void:
	var state: GameState = _simulation.state
	var room: RoomState = _room_with_door()
	state.flags.erase(ResearchPerks.BLAST_DOOR)
	SimClock.start(_simulation)
	SimClock.pause()
	var list := RoomDoorList.new()
	add_child(list)
	list.show_room(room)
	assert_array(_key_labels(list)).not_contains(["ROOM_DOOR_UPGRADE_KEY"])
	state.flags[ResearchPerks.BLAST_DOOR] = true
	list.refresh()
	assert_array(_key_labels(list)).contains(["ROOM_DOOR_UPGRADE_KEY"])
	assert_str(_key(list, "ROOM_DOOR_UPGRADE_KEY").icon_id).is_equal("blast_door")
	var door: RoomDoorState = room.doors[0]
	door.kind = RoomDoorState.Kind.BLAST
	state.research.done.erase(&"door_plating")
	list.refresh()
	assert_array(_key_labels(list)).contains(["ROOM_DOOR_SEAL_KEY"])
	assert_array(_key_labels(list)).not_contains(["ROOM_DOOR_PLATING_KEY"])
	state.research.done.append(&"door_plating")
	list.refresh()
	assert_array(_key_labels(list)).contains(["ROOM_DOOR_PLATING_KEY"])
	list.free()
	SimClock.stop()


func _key_labels(list: RoomDoorList) -> Array[String]:
	var labels: Array[String] = []
	for key: RefKey in _keys(list):
		labels.append(key.label)
	return labels


func _key(list: RoomDoorList, label: String) -> RefKey:
	for key: RefKey in _keys(list):
		if key.label == label:
			return key
	return null


func _keys(list: RoomDoorList) -> Array[RefKey]:
	var found: Array[RefKey] = []
	for row: Node in list.get_children():
		for child: Node in row.get_children():
			if child is RefKey:
				found.append(child)
	return found


# The two ends of the edge of [param cell] on [param side] (RoomDoorState.STEPS order).
func _edge_points(cell: Rect2, side: int) -> Array[Vector2]:
	var top_right := Vector2(cell.end.x, cell.position.y)
	var bottom_left := Vector2(cell.position.x, cell.end.y)
	match side:
		0:
			return [top_right, cell.end]
		1:
			return [cell.position, bottom_left]
		2:
			return [bottom_left, cell.end]
	return [cell.position, top_right]


## The rows are rebuilt as the clock runs (in _process, before the card's own); the open drawer
## keeps its height on every drawn frame, and fits its rows.
func test_the_open_drawer_keeps_its_height_when_the_rows_are_rebuilt() -> void:
	var old: Simulation = SimClock.simulation
	SimClock.simulation = _simulation
	var card: RoomCard = _view.get_node(^"%RoomCard")
	var panel: RoomPanel = _view.get_room_panel()
	_view.get_plan().select(_room_with_door().id)
	card.toggle_drawer()
	for frame: int in 3:
		await get_tree().process_frame
	var tall: float = card.size.y
	assert_float(card.size.y - panel.position.y).is_equal_approx(
		panel.get_combined_minimum_size().y + 14.0, 0.5
	)
	var ticker: Timer = auto_free(Timer.new())
	_root.add_child(ticker)
	_root.move_child(ticker, 0)
	ticker.timeout.connect(_view._refresh)
	ticker.start(0.001)
	for frame: int in 8:
		await get_tree().process_frame
		assert_float(card.size.y).is_equal(tall)
	SimClock.simulation = old
