## The Office desk (owner, 2026-12-28): the clipboard reads the funds and their history, unread
## documents lie in the tray, the opening orders lie on the desk while the checklist is open and
## tick themselves, the desk is on emergency light in a blackout, every thing on it can be
## clicked and is named, and the side tabs go from section to section.
## Bible: docs/content/interface-reference.md section 10
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null


func before_test() -> void:
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 4
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()
	_shell.view_switcher.show_station(&"office")
	await _runner.simulate_frames(2)


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()
	GameStart.reset()


func _desk() -> OfficeView:
	return _shell.view_switcher.get_view(ViewSwitcher.OFFICE) as OfficeView


func _state() -> GameState:
	return SimClock.simulation.state


func test_the_ledger_reads_funds_and_history() -> void:
	var state: GameState = _state()
	state.committee.funds_history.assign([100, 200, 150])
	_desk().refresh()
	assert_str(_desk().desk.ledger.get_funds_text()).is_equal(
		MoneyLabel.format_k(state.budget.funds_k)
	)
	assert_array(_desk().desk.ledger.get_plotted()).is_equal([100, 200, 150])


func test_unread_documents_lie_in_the_tray() -> void:
	var state: GameState = _state()
	for id: StringName in state.archive.received:
		if not state.archive.is_read(id):
			state.archive.read[id] = true
	_desk().refresh()
	assert_bool(_part("Paper1").visible).is_false()
	state.archive.received.append(&"doc_test_one")
	_desk().refresh()
	assert_bool(_part("Paper1").visible).is_true()
	assert_bool(_part("Paper2").visible).is_false()
	assert_str(_desk().desk.spot(&"Documents").detail).contains("1")


func test_the_orders_hang_while_the_checklist_is_open() -> void:
	var state: GameState = _state()
	_desk().refresh()
	assert_bool(_desk().desk.spot(&"Orders").visible or _part("Orders").visible).is_false()
	state.factions.used.append(OpeningChecklist.BRIEFING)
	_desk().refresh()
	assert_bool(_desk().desk.spot(&"Orders").visible and _part("Orders").visible).is_true()
	var expected: Array[bool] = []
	for line: StringName in OpeningChecklist.LINES:
		expected.append(OpeningChecklist.is_done(state, line))
	assert_array(_desk().desk.orders.get_ticks()).is_equal(expected)
	_desk().desk.spot(&"Orders").pressed.emit()
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("base")


func test_the_desk_is_on_emergency_light_in_a_blackout() -> void:
	_desk().refresh()
	assert_bool(_desk().desk.is_blackout()).is_equal(PowerAlarm.is_blackout(_state()))
	assert_bool(_desk().desk.is_blackout()).is_true()


## Every thing on the desk has a place to click inside the window, a name of its own, and
## opens something; no place hides another one whole.
func test_every_thing_on_the_desk_can_be_clicked_and_is_named() -> void:
	assert_bool(_shell.view_switcher.get_tab_bar().visible).is_false()
	_desk().refresh()
	await _runner.simulate_frames(2)
	var window: Rect2 = _desk().desk.get_global_rect()
	var names: Array[String] = []
	for thing: StringName in DeskText.TITLES:
		var spot: DeskSpot = _desk().desk.spot(thing)
		var box: Rect2 = spot.get_global_rect()
		(
			assert_bool(window.grow(4.0).encloses(box))
			. override_failure_message(str(thing, box))
			. is_true()
		)
		assert_bool(spot._has_point(spot.size * 0.5)).override_failure_message(thing).is_true()
		assert_str(spot.get_title()).is_not_empty()
		assert_array(names).not_contains([spot.get_title()])
		names.append(spot.get_title())
		assert_bool(OfficeView.THINGS.has(thing)).is_true()


## The tabs show only beside an open section, and the open one is marked.
func test_the_tabs_go_from_section_to_section() -> void:
	var desk: OfficeView = _desk()
	assert_bool(desk.tabs.visible).is_false()
	desk.desk.spot(&"Phone").pressed.emit()
	assert_bool(desk.factions.visible and desk.tabs.visible).is_true()
	assert_bool(desk.tabs.get_tab(&"factions").is_open).is_true()
	desk.tabs.get_tab(&"requests").pressed.emit()
	assert_bool(desk.board.visible and not desk.factions.visible).is_true()
	assert_bool(desk.tabs.get_tab(&"factions").is_open).is_false()
	desk.tabs.get_tab(&"finances").pressed.emit()
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("command")
	var finances: CommandView = _shell.view_switcher.get_view(&"command") as CommandView
	assert_bool(finances.backdrop.tabs.get_tab(&"finances").is_open).is_true()
	finances.backdrop.tabs.get_tab(&"requests").pressed.emit()
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("office")
	assert_bool(desk.board.visible).is_true()


func test_a_still_desk_is_not_drawn_again() -> void:
	var stage: DeskStage = _desk().desk.stage
	stage.wake()
	assert_bool(stage.is_awake()).is_true()
	for _frame: int in DeskStage.FRAMES:
		stage._on_drawn()
	assert_bool(stage.is_awake()).is_false()
	assert_int(stage.get_view().render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)


## Every drawer, folder and book laid on the desk has the DESK key in the same corner, clear
## of its tabs, and it goes back to the bare desk.
func test_the_desk_key_goes_back_from_every_drawer() -> void:
	var desk: OfficeView = _desk()
	assert_bool(desk.desk_key.visible).is_false()
	var world_id: StringName = _state().galaxy.all_worlds()[1].id
	var openers: Array[Callable] = [
		desk.open_locations, desk.open_factions, desk.open_log, desk.open_record.bind(world_id)
	]
	for opener: Callable in openers:
		opener.call()
		desk.refresh()
		await _runner.simulate_frames(2)
		var key: Rect2 = desk.desk_key.get_global_rect()
		assert_bool(desk.desk_key.visible and not desk.desk.visible).is_true()
		for tab: Control in _tabs_shown(desk):
			assert_bool(key.intersects(tab.get_global_rect())).is_false()
		desk.desk_key.pressed.emit()
		assert_bool(desk.desk_key.visible).is_false()
		assert_bool(desk.desk.visible).is_true()
		assert_array(_tabs_shown(desk)).is_empty()


## The dossier opened over a drawer puts the drawer away.
func test_the_dossier_closes_an_open_drawer() -> void:
	_state().recruitment.candidates.append(CandidateState.new())
	_state().recruitment.candidates[0].id = &"candidate_test"
	_desk().open_log()
	_desk().open_dossier(&"")
	assert_bool(_desk().dossier.visible).is_true()
	assert_bool(_desk().log_book.visible or _desk().desk_key.visible).is_false()


func _part(id: String) -> Node3D:
	return _desk().desk.stage.get_scene().part(id)


func _tabs_shown(desk: OfficeView) -> Array[Control]:
	var tabs: Array[Control] = []
	tabs.append_array(desk.locations.get_tabs())
	tabs.append_array(desk.factions.get_tabs())
	tabs.append_array(desk.log_book.get_tabs())
	tabs.append_array(desk.location_desk.get_tabs())
	return tabs.filter(func(tab: Control) -> bool: return tab.is_visible_in_tree())
