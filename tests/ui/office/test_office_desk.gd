## The Office desk (owner, 2026-12-16): the ledger reads the funds and their history, unread
## documents stick out of the cabinet, the opening orders hang on the rail while the checklist
## is open and tick themselves, the desk is on emergency light in a blackout, and the cabinet
## stands in the right panel's slot.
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
	assert_str(_desk().ledger.text).is_equal(MoneyLabel.format_k(state.budget.funds_k))
	assert_array(_desk().ledger.get_plotted()).is_equal([100, 200, 150])


func test_unread_documents_stick_out_of_the_documents_drawer() -> void:
	var state: GameState = _state()
	_desk().refresh()
	var drawer: CabinetDrawer = _desk().cabinet.get_drawer(&"documents")
	assert_int(drawer.sheets).is_equal(DeskRules.unread_documents(state))
	state.archive.received.append(&"doc_test_one")
	_desk().refresh()
	assert_int(drawer.sheets).is_equal(DeskRules.unread_documents(state))
	assert_int(_desk().cabinet.get_drawer(&"log").sheets).is_equal(0)


func test_the_orders_hang_while_the_checklist_is_open() -> void:
	var state: GameState = _state()
	_desk().refresh()
	assert_bool(_desk().orders.visible).is_false()
	state.factions.used.append(OpeningChecklist.BRIEFING)
	_desk().refresh()
	assert_bool(_desk().orders.visible).is_true()
	var expected: Array[bool] = []
	for line: StringName in OpeningChecklist.LINES:
		expected.append(OpeningChecklist.is_done(state, line))
	assert_array(_desk().orders.get_ticks()).is_equal(expected)
	_desk().orders.pressed.emit()
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("base")


func test_the_desk_is_on_emergency_light_in_a_blackout() -> void:
	_desk().refresh()
	assert_bool(_desk().surface.is_blackout()).is_equal(PowerAlarm.is_blackout(_state()))
	assert_bool(_desk().surface.is_blackout()).is_true()


func test_the_desk_fills_the_window_and_the_cabinet_takes_the_right_slot() -> void:
	assert_bool(_shell.view_switcher.get_tab_bar().visible).is_false()
	var cabinet: Rect2 = _desk().cabinet.get_global_rect()
	assert_float(cabinet.position.x).is_equal_approx(1536.0, 1.0)
	assert_float(cabinet.size.x).is_equal_approx(368.0, 1.0)
	for drawer: Button in _desk().cabinet.get_buttons():
		assert_bool(cabinet.encloses(drawer.get_global_rect())).is_true()
