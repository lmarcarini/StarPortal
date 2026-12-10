## Tests for the UI audio driver (M17-02): which sound each kind of key makes.
## Design: docs/content/m17-sound.md section 4.
extends GdUnitTestSuite

var _audio: AudioService = null
var _driver: UiAudioDriver = null


func before_test() -> void:
	_audio = AudioService.new()
	_audio.follow_sim_clock = false
	add_child(_audio)
	_driver = _audio.drivers.filter(func(d: AudioDriver) -> bool: return d is UiAudioDriver)[0]
	_driver.hover_gap_ms = 0


func after_test() -> void:
	_audio.free()
	_audio = null


func _press(button: BaseButton) -> void:
	add_child(button)
	button.pressed.emit()
	button.free()


func test_every_ui_id_has_files_and_an_entry() -> void:
	for id: StringName in SoundBankUi.entries():
		var entry: SoundEntry = SoundBankUi.entries()[id]
		assert_bool(entry.takes.size() > 0).is_true()
		for path: String in entry.takes:
			assert_bool(ResourceLoader.exists(path)).is_true()
	assert_int(SoundBankUi.entries().size()).is_equal(11)


func test_ref_key_clicks() -> void:
	_press(RefKey.new())
	assert_array(_audio.debug_log).is_equal([&"ui_click"])


func test_lamp_switch_follows_state() -> void:
	var lamp := LampSwitch.new()
	add_child(lamp)
	lamp.button_pressed = true
	lamp.pressed.emit()
	lamp.button_pressed = false
	lamp.pressed.emit()
	lamp.free()
	assert_array(_audio.debug_log).is_equal([&"ui_toggle_on", &"ui_toggle_off"])


func test_lever_and_glyph_key() -> void:
	_press(Lever.new())
	_press(GlyphKey.new())
	assert_array(_audio.debug_log).is_equal([&"ui_lever", &"ui_stone_key"])


func test_metadata_picks_the_sound() -> void:
	var none := RefKey.new()
	none.set_meta(&"ui_sound", &"none")
	_press(none)
	assert_array(_audio.debug_log).is_empty()
	var confirm := BigKey.new()
	confirm.set_meta(&"ui_sound", &"select")
	_press(confirm)
	var cancel := IconKey.new()
	cancel.set_meta(&"ui_sound", &"back")
	_press(cancel)
	assert_array(_audio.debug_log).is_equal([&"ui_select", &"ui_back"])


func test_hover_enabled_only_and_not_doubled_with_focus() -> void:
	var key := RefKey.new()
	add_child(key)
	key.mouse_entered.emit()
	assert_array(_audio.debug_log).is_equal([&"ui_hover"])
	key.disabled = true
	key.mouse_entered.emit()
	key.focus_entered.emit()
	assert_int(_audio.debug_log.size()).is_equal(1)
	key.disabled = false
	_driver.hover_gap_ms = 100000
	key.focus_entered.emit()
	assert_int(_audio.debug_log.size()).is_equal(1)
	_driver.hover_gap_ms = 0
	key.focus_entered.emit()
	assert_int(_audio.debug_log.size()).is_equal(2)
	key.free()


func test_disabled_press_is_refused() -> void:
	var key := RefKey.new()
	add_child(key)
	key.disabled = true
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	key.gui_input.emit(click)
	key.free()
	assert_array(_audio.debug_log).is_equal([&"ui_refused"])


func test_view_change_plays_after_the_first_view() -> void:
	_audio.set_view(&"gate_room")
	assert_array(_audio.debug_log).is_empty()
	_audio.set_view(&"base")
	assert_array(_audio.debug_log).is_equal([&"ui_view"])


func test_hooks_buttons_added_to_the_tree() -> void:
	var key := RefKey.new()
	add_child(key)
	key.pressed.emit()
	key.free()
	assert_array(_audio.debug_log).is_equal([&"ui_click"])
