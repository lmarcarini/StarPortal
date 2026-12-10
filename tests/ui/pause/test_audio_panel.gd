## The Fader widget (mouse, keyboard, gamepad) and the pause menu's AUDIO section: the
## faders write the audio settings live, release previews play, the menu muffles while open.
## Bible: docs/content/m17-sound.md section 6
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"


func after_test() -> void:
	Settings.reset_section(&"audio")
	Audio.set_menu_muffle(false)
	Audio.debug_log.clear()


func _fader() -> Fader:
	var fader: Fader = auto_free(Fader.new())
	add_child(fader)
	fader.size = Vector2(520, 48)
	return fader


func _key(action: StringName) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _click(fader: Fader, x: float, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = Vector2(x, 24)
	fader._gui_input(event)


func test_keyboard_and_gamepad_step_five_percent() -> void:
	var fader: Fader = _fader()
	fader.set_value_no_signal(0.5)
	var changes: Array[float] = []
	var releases: Array[int] = [0]
	fader.value_changed.connect(func(v: float) -> void: changes.append(v))
	fader.released.connect(func() -> void: releases[0] += 1)
	fader._gui_input(_key(&"ui_right"))
	assert_int(fader.percent()).is_equal(55)
	fader._gui_input(_key(&"ui_left"))
	fader._gui_input(_key(&"ui_left"))
	assert_int(fader.percent()).is_equal(45)
	assert_int(changes.size()).is_equal(3)
	assert_int(releases[0]).is_equal(3)


func test_value_clamps_at_both_ends() -> void:
	var fader: Fader = _fader()
	fader.set_value_no_signal(0.98)
	fader._gui_input(_key(&"ui_right"))
	assert_int(fader.percent()).is_equal(100)
	fader._gui_input(_key(&"ui_right"))
	assert_int(fader.percent()).is_equal(100)
	fader.set_value_no_signal(0.02)
	fader._gui_input(_key(&"ui_left"))
	assert_int(fader.percent()).is_equal(0)


func test_mouse_click_and_drag_set_the_value_and_release_signals() -> void:
	var fader: Fader = _fader()
	var releases: Array[int] = [0]
	fader.released.connect(func() -> void: releases[0] += 1)
	var track: Rect2 = fader.track_rect()
	_click(fader, track.position.x + track.size.x * 0.25, true)
	assert_int(fader.percent()).is_equal(25)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = Vector2(track.position.x + track.size.x * 0.8, 24)
	fader._gui_input(motion)
	assert_int(fader.percent()).is_equal(80)
	assert_int(releases[0]).is_equal(0)
	_click(fader, track.end.x, false)
	assert_int(releases[0]).is_equal(1)
	motion.position = Vector2(track.position.x, 24)
	fader._gui_input(motion)
	assert_int(fader.percent()).is_equal(80)


func test_faders_write_the_settings_live() -> void:
	var panel: AudioPanel = auto_free(AudioPanel.new())
	add_child(panel)
	for key: StringName in AudioPanel.FADERS:
		panel.fader(key).set_value(0.35)
		assert_float(Settings.get_float(&"audio", key)).is_equal_approx(0.35, 0.001)
	Settings.set_value(&"audio", &"master", 0.0)
	assert_float(panel.fader(&"master").get_value()).is_equal(0.0)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioBuses.MASTER))).is_true()
	panel.mute_switch().button_pressed = false
	assert_bool(Settings.get_bool(&"audio", &"mute_unfocused")).is_false()


func test_release_previews_effects_and_voice_only() -> void:
	var panel: AudioPanel = auto_free(AudioPanel.new())
	add_child(panel)
	Audio.debug_log.clear()
	panel.fader(&"master").released.emit()
	panel.fader(&"music").released.emit()
	assert_array(Audio.debug_log).is_empty()
	panel.fader(&"effects").released.emit()
	panel.fader(&"voice").released.emit()
	assert_array(Audio.debug_log).contains_exactly([&"ui_click", &"voice_human_female"])


func test_the_menu_holds_the_section_and_muffles_while_open() -> void:
	var shell: ShellScript = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	add_child(shell)
	await await_idle_frame()
	var menu: PauseMenu = shell.pause_menu
	assert_bool(menu.audio.is_visible_in_tree()).is_false()
	menu.open()
	assert_bool(menu.audio.is_visible_in_tree()).is_false()
	menu.sound_button.pressed.emit()
	assert_bool(menu.audio.is_visible_in_tree()).is_true()
	assert_bool(menu.audio.get_controls()[0].focus_next.is_empty()).is_false()
	var bus: int = AudioServer.get_bus_index(AudioBuses.VOICE)
	assert_bool(AudioServer.is_bus_effect_enabled(bus, AudioBuses.MUFFLE_EFFECT)).is_true()
	menu.close()
	assert_bool(AudioServer.is_bus_effect_enabled(bus, AudioBuses.MUFFLE_EFFECT)).is_false()
	shell.queue_free()
	await await_idle_frame()
