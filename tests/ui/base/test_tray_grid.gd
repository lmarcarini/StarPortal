## The Build and Staff trays opened as a grid (owner request 2026-12-31): the key shows when the
## row is too long, the grid shows every tile, and a pick, Esc or a drag gives the base back.
## Bible: docs/content/interface-reference.md section 8
extends GdUnitTestSuite

const BASE_SCENE: String = "res://src/ui/views/base/base_view.tscn"

var _root: Control = null
var _view: BaseView = null
var _tabs: BaseViewTabs = null
var _grid: TrayGrid = null


func before_test() -> void:
	_root = Control.new()
	_root.size = Vector2(1920, 1080)
	_view = (load(BASE_SCENE) as PackedScene).instantiate() as BaseView
	_root.add_child(_view)
	add_child(_root)
	_view.size = _root.size
	var state: GameState = ResearchFixture.state()
	state.clock.is_paused = true
	state.unlocks.rooms.assign(BuildPalette.ROOMS)
	_add_people(state, 14)
	var simulation := Simulation.new(state)
	SimClock.start(simulation)
	_view.setup(simulation)
	_tabs = _view.get_node(^"Tabs") as BaseViewTabs
	_grid = _tabs.tray_grid
	_grid.refresh()


func after_test() -> void:
	SimClock.stop()
	_root.free()


func _add_people(state: GameState, count: int) -> void:
	for k: int in count:
		var person: PersonState = PersonState.from_dict(state.staff.people[0].to_dict())
		person.id = StringName("extra_%d" % k)
		person.room_id = &""
		state.staff.people.append(person)


func _frames() -> void:
	for i: int in 4:
		await get_tree().process_frame


## Every tile of [param flow] lies inside the tray, in rows of six.
func _assert_all_seen(flow: TrayFlow) -> void:
	var tray: Rect2 = (_view.get_node(^"%Tray") as Control).get_global_rect()
	var tiles: Array[Button] = flow.tiles()
	assert_int(tiles.size()).is_greater(TrayFlow.COLUMNS)
	for tile: Button in tiles:
		assert_bool(tray.encloses(tile.get_global_rect())).is_true()
	assert_float(tiles[TrayFlow.COLUMNS].position.y).is_greater(tiles[0].position.y)


func test_the_key_opens_build_and_staff_as_grids_clear_of_the_ring() -> void:
	assert_bool(_grid.key.visible).is_true()
	assert_bool(_grid.is_open()).is_false()
	_grid.key.pressed.emit()
	await _frames()
	_assert_all_seen(_view.get_palette().flow)
	assert_bool(_grid.get_rect().intersects(RingLayout.REGIONS[&"ring"])).is_false()
	_view.get_sub_tabs().show_tab(BaseSubTabs.STAFF)
	await _frames()
	assert_bool(_grid.is_open()).is_true()
	_assert_all_seen(_tabs.staff_tab.flow)
	_grid.key.pressed.emit()
	assert_bool(_grid.is_open()).is_false()
	var tray: Control = _view.get_node(^"%Tray") as Control
	assert_vector(tray.position).is_equal(BaseLayout.REGIONS[&"base_console_tray"].position)


func test_power_stays_a_row_and_a_short_row_has_no_key() -> void:
	_grid.toggle()
	_view.get_sub_tabs().show_tab(BaseSubTabs.ENERGY)
	_grid.refresh()
	assert_bool(_grid.is_open()).is_false()
	assert_bool(_grid.key.visible).is_false()
	var state: GameState = SimClock.simulation.state
	state.staff.people.resize(3)
	_view.get_sub_tabs().show_tab(BaseSubTabs.STAFF)
	_grid.refresh()
	assert_bool(_grid.key.visible).is_false()
	assert_bool(_grid.is_open()).is_false()


func test_a_pick_or_esc_closes_the_grid() -> void:
	_grid.toggle()
	_view.get_palette().get_room_button(&"room_corridor").pressed.emit()
	assert_bool(_grid.is_open()).is_false()
	assert_bool(_view.get_build().get_ghost().is_placing()).is_true()
	_view.get_build().get_ghost().stop(true)
	_view.get_sub_tabs().show_tab(BaseSubTabs.STAFF)
	_grid.toggle()
	assert_bool(_grid.is_open()).is_true()
	_tabs.staff_tab.rows()[9].pressed.emit()
	assert_bool(_grid.is_open()).is_false()
	_grid.toggle()
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	assert_bool(_tabs.handle_input(esc)).is_true()
	assert_bool(_grid.is_open()).is_false()


func test_a_drag_folds_the_grid_and_then_it_opens_again() -> void:
	_view.get_sub_tabs().show_tab(BaseSubTabs.STAFF)
	_grid.toggle()
	await _frames()
	var tile: Button = _tabs.staff_tab.rows()[13]
	var data: Variant = tile._get_drag_data(Vector2.ZERO)
	tile.force_drag(data, null)
	await _frames()
	assert_bool(_grid.is_open()).is_false()
	var tray: Rect2 = (_view.get_node(^"%Tray") as Control).get_global_rect()
	assert_bool(tray.encloses(tile.get_global_rect())).is_true()
	get_viewport().gui_cancel_drag()
	await _frames()
	assert_bool(_grid.is_open()).is_true()


func test_the_room_card_stands_clear_of_the_grid() -> void:
	_grid.toggle()
	var card: Vector2 = Vector2(336, 190)
	var at: Vector2 = BaseLayout.card_position(
		Vector2(200, 700), card, _view.size, _grid.right_edge()
	)
	assert_float(at.x).is_greater_equal(_grid.get_rect().end.x)
	assert_bool(Rect2(at, card).intersects(RingLayout.REGIONS[&"ring"])).is_false()
