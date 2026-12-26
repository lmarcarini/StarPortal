## The frame in the shell (M4.10-01): every item is in the focus ring and opens its screen, it is
## right after a load and while paused, and pt_BR fits at 150% in a 1280 × 720 window.
## Bible: docs/content/interface-pass.md section 3
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null
var _real_saves_dir: String = ""
var _real_locale: String = ""


func before_test() -> void:
	_real_saves_dir = SaveService.saves_dir
	_real_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	SaveService.saves_dir = "user://test_top_bar_new_%d" % Time.get_ticks_usec()
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 7
	ClassicStart.use_in_shell()
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()
	_shell.view_switcher.show_station(&"office")
	await _runner.simulate_frames(2)


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()
	var dir: DirAccess = DirAccess.open(SaveService.saves_dir)
	if dir != null:
		for file_name: String in dir.get_files():
			DirAccess.remove_absolute(SaveService.saves_dir.path_join(file_name))
	DirAccess.remove_absolute(SaveService.saves_dir)
	SaveService.saves_dir = _real_saves_dir
	TranslationServer.set_locale(_real_locale)


func test_every_item_is_focusable_and_in_the_ring() -> void:
	var bar: Frame = _shell.frame
	var buttons: Array[Button] = _shell.get_focus_order()
	for item: Button in [bar.beds_readout, bar.money_label, bar.power_readout]:
		assert_bool(buttons.has(item)).is_true()
		assert_int(item.focus_mode).is_equal(Control.FOCUS_ALL)


func test_beds_open_the_base() -> void:
	_shell.frame.beds_readout.pressed.emit()
	await _runner.simulate_frames(2)
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("base")


func test_power_opens_the_base_on_energy() -> void:
	_shell.frame.power_readout.pressed.emit()
	await _runner.simulate_frames(2)
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("base")
	var base: BaseView = _shell.view_switcher.get_view(ViewSwitcher.BASE) as BaseView
	assert_str(String(base.get_sub_tabs().shown())).is_equal("energy")


## Power is back with the readings (owner, 2026-12-22), the charge is the Ring's arc; no site plate.
func test_the_readings_are_funds_beds_and_power() -> void:
	var icons: Array[StringName] = []
	for cell: ResourceCell in ResourceCell.of(SimClock.simulation.state):
		icons.append(cell.icon)
	assert_array(icons).is_equal([&"funds", &"bed", &"power"])
	assert_int(_shell.frame.resources_plate.get_buttons().size()).is_equal(3)


## The charge follows the clock, and the lamp the address selected at the Gate.
func test_the_charge_lamp_follows_the_gate_selection_and_the_clock() -> void:
	var state: GameState = SimClock.simulation.state
	var plate: ResourcesPlate = _shell.frame.resources_plate
	var gate: GateStationView = (
		_shell.view_switcher.get_view(ViewSwitcher.GATE_ROOM) as GateStationView
	)
	PowerFixture.add_bank(state, 0)
	state.power.stored_mwh = 399.0
	assert_int(plate.get_charge_lamp()).is_equal(ChargeLamp.Look.NONE)
	assert_str(plate.get_charge_hint()).is_equal("FRAME_CHARGE_HINT")
	ResearchSystem.finish(state, state.research_defs[&"gate_calibration"], &"")
	var address: GateAddress = state.galaxy.address_of(
		ScriptedTrip.WORLD_ID, state.galaxy.home().origin_glyph
	)
	gate.get_console().select_composing(address)
	assert_int(plate.get_charge_lamp()).is_equal(ChargeLamp.Look.LIT)
	var need: float = GateQueries.lock_energy_mwh(state, address)
	assert_str(plate.get_charge_hint()).contains("%d MWh" % ceili(need))
	state.power.stored_mwh = 0.0
	EventBus.tick_advanced.emit(state.clock.tick)
	assert_int(plate.get_charge_lamp()).is_equal(ChargeLamp.Look.DARK)
	assert_str(_shell.frame.ring.charge_text()).starts_with("0/")


func test_readouts_show_state_while_paused_and_after_a_load() -> void:
	var bar: Frame = _shell.frame
	var state: GameState = SimClock.simulation.state
	assert_str(bar.money_label.text).contains(TopBarText.net_text(TopBarText.net_per_day(state)))
	assert_str(bar.beds_readout.text).is_equal(TopBarText.beds_text(state))
	assert_str(bar.power_readout.text).is_equal(TopBarText.power_text(state))
	assert_str(bar.ring.charge_text()).is_equal(TopBarText.charge_text(state))
	_shell.quick_save()
	SimClock.simulation.state.gate.incoming_faction = &"kindred"
	EventBus.incoming_wormhole.emit(&"kindred")
	assert_int(bar.wire.get_cards().filter(_is_incoming).size()).is_equal(1)
	_shell.quick_load()
	assert_array(bar.wire.get_cards().filter(_is_incoming)).is_empty()


## The interface scales with the window height (canvas_items, expand): a wider window adds
## space between the groups; the parts keep their size and never overlap.
func test_wider_windows_add_space_and_nothing_stretches() -> void:
	TranslationServer.set_locale("pt_BR")
	var frame: Frame = _shell.frame
	for width: float in [1920.0, 2560.0]:
		_shell.size = Vector2(width, 1080)
		await _runner.simulate_frames(2)
		var readings: Rect2 = frame.resources_plate.get_global_rect()
		var speed: Rect2 = frame.speed_plate.get_global_rect()
		assert_bool(readings.intersects(speed)).is_false()
		assert_float(speed.end.x).is_equal_approx(width - 16.0, 0.5)
		assert_float(speed.size.x).is_equal_approx(294.0, 0.5)
		assert_float(readings.position.x).is_equal_approx(16.0, 0.5)


func test_save_load_and_debug_left_the_screen() -> void:
	var frame: Frame = _shell.frame
	assert_int(frame.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_object(frame.find_child("*Save*", true, false)).is_null()
	for button: Button in _shell.get_focus_order():
		assert_str(button.text).is_not_equal(button.tr(&"UI_SAVE"))
		assert_str(button.text).is_not_equal(button.tr(&"UI_DEBUG_SET_FLAG"))


func test_speed_plate_has_one_labelled_key_per_speed() -> void:
	var plate: SpeedPlate = _shell.frame.speed_plate
	var labels: Array[String] = []
	for key: RefKey in plate.speed_keys:
		labels.append(key.label)
	assert_array(labels).is_equal(["1×", "3×", "10×"])
	assert_int(plate.get_buttons().size()).is_equal(5)
	for key: Button in plate.get_buttons():
		assert_bool(Rect2(Vector2.ZERO, plate.size).encloses(key.get_rect())).is_true()


func test_each_speed_key_runs_the_clock_at_its_speed_and_lights() -> void:
	var plate: SpeedPlate = _shell.frame.speed_plate
	var clock: ClockState = SimClock.simulation.state.clock
	SimClock.pause()
	for i: int in plate.speed_keys.size():
		plate.speed_keys[i].pressed.emit()
		assert_bool(clock.is_paused).is_false()
		assert_int(clock.speed_index).is_equal(SpeedPlate.SPEED_INDICES[i])
		assert_object(plate.key_for(clock)).is_same(plate.speed_keys[i])
		assert_int(plate.speed_keys[i].style).is_equal(RefPaint.KeyStyle.AMBER)
		assert_int(plate.pause_key.style).is_equal(RefPaint.KeyStyle.STEEL)
	plate.pause_key.pressed.emit()
	assert_bool(clock.is_paused).is_true()
	plate.refresh()
	assert_int(plate.pause_key.style).is_equal(RefPaint.KeyStyle.AMBER)


func test_a_speed_key_resumes_at_the_speed_kept_through_a_pause() -> void:
	var plate: SpeedPlate = _shell.frame.speed_plate
	var clock: ClockState = SimClock.simulation.state.clock
	plate.speed_keys[2].pressed.emit()
	plate.pause_key.pressed.emit()
	assert_int(clock.speed_index).is_equal(3)
	SimClock.resume()
	assert_int(clock.speed_index).is_equal(3)
	SimClock.pause()


func _is_incoming(card: WireCardData) -> bool:
	return card.kind == &"incoming_call"
