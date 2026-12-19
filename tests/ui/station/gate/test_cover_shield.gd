## Tests for the cover shield (owner playtest 2026-12-17): with the portal view, the alien panel
## or the team report up over the Gate station, the pointer reaches only the screen on top: not
## the console, rack or rail drawn under it, and not the frame hidden under it. Once the screen
## goes, the keys under it take the pointer again. A plain unit case checks the rule: siblings
## at or below the top cover lose the mouse, those drawn above it keep it.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal view)
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"
const SCENARIO: String = "res://data/scenarios/scenario_gate_station.json"
## Pixels between two points of the pointer sweep.
const STEP: float = 40.0

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null


func before_test() -> void:
	TranslationServer.set_locale("en")
	var loaded: Result = SaveService.load_file(SCENARIO, GameDefs.from_registry(Registry))
	assert_bool(loaded.is_ok).override_failure_message(str(loaded.detail)).is_true()
	var state: GameState = loaded.value
	GameStart.start_scenario(&"gate_station", state)
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_runner = scene_runner(_shell)
	await _runner.simulate_frames(3)
	_shell.view_switcher.show_view(ViewSwitcher.GATE_ROOM)
	await _runner.simulate_frames(2)


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()
	GameStart.reset()


func _gate() -> GateStationView:
	return _shell.view_switcher.get_view(ViewSwitcher.GATE_ROOM) as GateStationView


## The control under the pointer at [param point] (the shell's pixels; the window may be
## scaled from them).
func _hovered_at(point: Vector2) -> Control:
	var motion := InputEventMouseMotion.new()
	motion.position = _shell.get_viewport().get_final_transform() * point
	motion.global_position = motion.position
	_shell.get_viewport().push_input(motion)
	return _shell.get_viewport().gui_get_hovered_control()


## Every control outside [param cover] (and other than the Gate view's own backdrop) that the
## pointer reaches anywhere on the shell.
func _leaks(cover: Control) -> Array[String]:
	var found: Array[String] = []
	var y: float = STEP * 0.5
	while y < _shell.size.y:
		var x: float = STEP * 0.5
		while x < _shell.size.x:
			var hovered: Control = _hovered_at(Vector2(x, y))
			var inside: bool = hovered == cover or cover.is_ancestor_of(hovered)
			if hovered != null and not inside and hovered != _gate():
				var path: String = str(hovered.get_path())
				if not found.has(path):
					found.append(path)
			x += STEP
		y += STEP
	return found


## Dials the first world that opens and runs until the wormhole is open.
func _open_wormhole() -> void:
	var simulation: Simulation = SimClock.simulation
	var galaxy: GalaxyCatalogue = simulation.state.galaxy
	for world: WorldRecord in galaxy.all_worlds():
		if world.id == galaxy.home().id:
			continue
		simulation.submit(
			DialCommand.create(galaxy.address_of(world.id, galaxy.home().origin_glyph))
		)
		for tick: int in 40:
			if simulation.state.gate.mode != GateState.RingMode.DIALING:
				break
			simulation.advance_tick()
		if simulation.state.gate.mode == GateState.RingMode.LOCKED:
			return
		for tick: int in 5:
			simulation.advance_tick()


func test_the_portal_view_keeps_the_pointer_off_the_station_and_frame() -> void:
	_open_wormhole()
	assert_int(SimClock.simulation.state.gate.mode).is_equal(GateState.RingMode.LOCKED)
	var portal: PortalView = _gate().portal
	portal.open()
	await _runner.simulate_frames(2)
	assert_bool(portal.visible).is_true()
	assert_array(_leaks(portal)).is_empty()
	portal.leave()
	await _runner.simulate_frames(2)
	var main_key: Button = _gate().get_console().get_main_key()
	var centre: Vector2 = main_key.get_global_rect().get_center()
	assert_object(_hovered_at(centre)).is_same(main_key)
	assert_int(_shell.frame.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)


func test_the_alien_panel_keeps_the_pointer_off_the_frame() -> void:
	_gate().open_alien_panel()
	await _runner.simulate_frames(2)
	assert_array(_leaks(_gate().get_alien_panel())).is_empty()


func test_the_team_report_keeps_the_pointer_off_the_frame() -> void:
	_gate().get_team_report().show()
	await _runner.simulate_frames(2)
	assert_array(_leaks(_gate().get_team_report())).is_empty()


func test_siblings_at_or_below_the_top_cover_lose_the_mouse() -> void:
	var parent := Control.new()
	var under := Control.new()
	var cover := Control.new()
	var over := Control.new()
	cover.z_index = 4
	over.z_index = 6
	under.z_index = 4
	cover.add_to_group(CoverShield.GROUP)
	for child: Control in [under, cover, over]:
		parent.add_child(child)
	CoverShield.apply(parent)
	assert_int(under.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_DISABLED)
	assert_int(over.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)
	cover.hide()
	CoverShield.apply(parent)
	assert_int(under.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)
	parent.free()


func test_a_cover_shown_after_a_higher_one_takes_the_mouse_back() -> void:
	var parent := Control.new()
	var low := Control.new()
	var high := Control.new()
	low.z_index = 4
	high.z_index = 5
	for child: Control in [low, high]:
		child.add_to_group(CoverShield.GROUP)
		parent.add_child(child)
	low.hide()
	CoverShield.apply(parent)
	assert_int(low.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_DISABLED)
	high.hide()
	low.show()
	CoverShield.apply(parent)
	assert_int(low.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)
	parent.free()


## A dial from a destination card plays on the alien panel (drawn over the portal view), then
## the panel gives way to the portal view: its keys take the pointer and the click.
func test_the_portal_view_after_a_dial_takes_the_pointer() -> void:
	_gate().get_rack().get_cards()[0].pressed.emit()
	await _runner.simulate_frames(2)
	_gate().get_console().press_main_key()
	await _runner.simulate_frames(2)
	_gate().get_alien_panel().finish_lock()
	await _runner.simulate_frames(2)
	var portal: PortalView = _gate().portal
	assert_bool(portal.visible).is_true()
	var leave: Control = portal.find_child("LeaveOpen", true, false) as Control
	var centre: Vector2 = leave.get_global_rect().get_center()
	assert_object(_hovered_at(centre)).is_same(leave)
	_click(centre)
	await _runner.simulate_frames(2)
	assert_bool(portal.visible).is_false()


## A left click at [param point] (the shell's pixels).
func _click(point: Vector2) -> void:
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		click.position = _shell.get_viewport().get_final_transform() * point
		click.global_position = click.position
		_shell.get_viewport().push_input(click)
