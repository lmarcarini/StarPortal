## Tests for the Audio service (M17-01): bank, buses and volumes, one-shots, loops, drivers.
## Each test builds its own AudioService (not the autoload) with follow_sim_clock off.
## Design: docs/content/m17-sound.md sections 2 and 3.
extends GdUnitTestSuite

var _audio: AudioService = null


func before_test() -> void:
	_audio = AudioService.new()
	_audio.follow_sim_clock = false
	add_child(_audio)


func after_test() -> void:
	_audio.set_menu_muffle(false)
	_audio.set_focused(true)
	_audio.free()
	_audio = null


func _simulation() -> Simulation:
	return Simulation.new(GameState.new())


# --- bank


func test_merged_bank_has_the_test_entries_and_unique_ids() -> void:
	var bank: SoundBank = SoundBank.merged()
	assert_bool(bank.has(&"test_beep")).is_true()
	var beep: SoundEntry = bank.get_entry(&"test_beep")
	assert_array(beep.takes).contains_exactly(["res://audio/sfx/test/test_beep_1.ogg"])
	assert_bool(bank.get_entry(&"test_loop").loop).is_true()


func test_bank_merges_group_files_and_keeps_first_duplicate() -> void:
	var bank := SoundBank.new()
	var first: SoundEntry = SoundEntry.make(SoundBank.takes("ui", "a", 2), &"UI")
	bank.add_all({&"a": first, &"b": SoundEntry.make(SoundBank.takes("ui", "b"), &"UI")})
	assert_int(bank.entries.size()).is_equal(2)
	assert_array(first.takes).contains_exactly(
		["res://audio/sfx/ui/a_1.ogg", "res://audio/sfx/ui/a_2.ogg"]
	)
	assert_object(bank.get_entry(&"a")).is_same(first)


func test_entry_options() -> void:
	var entry: SoundEntry = SoundEntry.make(
		[], &"World", {&"pitch_jitter": 0.05, &"max_voices": 2, &"cooldown_s": 0.1}
	)
	assert_float(entry.pitch_jitter).is_equal(0.05)
	assert_int(entry.max_voices).is_equal(2)
	assert_float(entry.cooldown_s).is_equal(0.1)
	assert_bool(entry.stops_on_pause).is_false()


# --- buses and settings


func test_bus_layout_has_every_bus_and_routing() -> void:
	for bus: StringName in [
		&"Master", &"Music", &"Effects", &"UI", &"World", &"Gate", &"Voice", &"Radio", &"Ambience"
	]:
		assert_bool(AudioBuses.exists(bus)).is_true()
	var routes: Dictionary[StringName, String] = {
		&"UI": "Effects",
		&"World": "Effects",
		&"Gate": "World",
		&"Radio": "Voice",
		&"Voice": "Master",
		&"Music": "Master",
		&"Effects": "Master",
		&"Ambience": "Master"
	}
	for bus: StringName in routes:
		assert_str(AudioServer.get_bus_send(AudioServer.get_bus_index(bus))).is_equal(routes[bus])


func test_volume_mapping_and_zero_mutes() -> void:
	_audio.apply_setting(&"music", 0.5)
	assert_float(AudioBuses.get_db(&"Music")).is_equal_approx(linear_to_db(0.5), 0.01)
	assert_bool(AudioBuses.is_muted(&"Music")).is_false()
	_audio.apply_setting(&"music", 0.0)
	assert_bool(AudioBuses.is_muted(&"Music")).is_true()
	_audio.apply_setting(&"music", 1.0)
	assert_bool(AudioBuses.is_muted(&"Music")).is_false()
	assert_float(AudioBuses.get_db(&"Music")).is_equal_approx(0.0, 0.01)
	assert_float(AudioBuses.linear_to_bus_db(0.0)).is_equal(AudioBuses.SILENT_DB)


func test_master_mutes_when_unfocused_only_if_the_setting_is_on() -> void:
	assert_bool(Settings.get_bool(&"audio", &"mute_unfocused")).is_true()
	_audio.set_focused(false)
	assert_bool(AudioBuses.is_muted(&"Master")).is_true()
	_audio.set_focused(true)
	assert_bool(AudioBuses.is_muted(&"Master")).is_false()


func test_menu_muffle_filters_and_lowers_world_buses_not_ui() -> void:
	_audio.set_menu_muffle(true)
	for bus: StringName in AudioBuses.MUFFLED:
		assert_bool(AudioBuses.is_effect_on(bus, AudioBuses.MUFFLE_EFFECT)).is_true()
	assert_float(AudioBuses.get_db(&"World")).is_equal_approx(-6.0, 0.01)
	assert_float(AudioBuses.get_db(&"UI")).is_equal_approx(0.0, 0.01)
	_audio.set_menu_muffle(false)
	assert_bool(AudioBuses.is_effect_on(&"Gate", AudioBuses.MUFFLE_EFFECT)).is_false()
	assert_float(AudioBuses.get_db(&"World")).is_equal_approx(0.0, 0.01)


func test_gate_bus_is_filtered_off_the_gate_view() -> void:
	_audio.set_view(&"base")
	assert_bool(AudioBuses.is_effect_on(&"Gate", AudioBuses.GATE_OFFSCREEN_EFFECT)).is_true()
	_audio.set_view(AudioService.GATE_VIEW)
	assert_bool(AudioBuses.is_effect_on(&"Gate", AudioBuses.GATE_OFFSCREEN_EFFECT)).is_false()
	assert_str(_audio.current_view()).is_equal("gate_room")


func test_radio_bus_has_band_pass_and_drive() -> void:
	var index: int = AudioServer.get_bus_index(&"Radio")
	assert_object(AudioServer.get_bus_effect(index, 0)).is_instanceof(AudioEffectBandPassFilter)
	assert_object(AudioServer.get_bus_effect(index, 1)).is_instanceof(AudioEffectDistortion)


# --- one-shots


func test_play_a_real_file_starts_a_player_on_its_bus() -> void:
	_audio.play(&"test_beep")
	assert_array(_audio.debug_log).contains_exactly([&"test_beep"])
	assert_array(_audio.debug_played).contains_exactly([&"test_beep"])
	assert_int(_audio.pool().voices_playing(&"test_beep")).is_equal(1)
	var player: AudioStreamPlayer = null
	for candidate: AudioStreamPlayer in _audio.pool().players():
		if candidate.playing:
			player = candidate
	assert_str(player.bus).is_equal("UI")


func test_unknown_id_and_missing_file_do_nothing() -> void:
	_audio.play(&"no_such_sound")
	_audio.bank.entries[&"ghost"] = SoundEntry.make(SoundBank.takes("test", "ghost"), &"UI")
	_audio.play(&"ghost")
	_audio.play(&"ghost")
	assert_array(_audio.debug_log).has_size(3)
	assert_array(_audio.debug_played).is_empty()
	assert_int(_audio.pool().voices_playing(&"ghost")).is_equal(0)
	assert_bool(_audio._warned.has(&"ghost")).is_true()
	assert_bool(_audio._warned.has(&"no_such_sound")).is_true()


func test_max_voices_replaces_the_oldest() -> void:
	for _i: int in 5:
		_audio.advance(0.01)
		_audio.play(&"test_beep")
	assert_int(_audio.pool().voices_playing(&"test_beep")).is_equal(2)
	assert_array(_audio.debug_played).has_size(5)


func test_cooldown_blocks_a_repeat_until_it_passes() -> void:
	_audio.bank.entries[&"slow"] = SoundEntry.make(
		SoundBank.takes("test", "test_beep"), &"UI", {&"cooldown_s": 0.5}
	)
	_audio.play(&"slow")
	_audio.advance(0.2)
	_audio.play(&"slow")
	assert_array(_audio.debug_played).has_size(1)
	_audio.advance(0.4)
	_audio.play(&"slow")
	assert_array(_audio.debug_played).has_size(2)


func test_a_loop_id_is_not_a_one_shot() -> void:
	_audio.play(&"test_loop")
	assert_array(_audio.debug_played).is_empty()


# --- loops


func test_loop_starts_fades_in_and_is_idempotent() -> void:
	_audio.start_loop(&"test_loop", &"k")
	_audio.start_loop(&"test_loop", &"k")
	assert_bool(_audio.is_loop_running(&"k")).is_true()
	assert_int(_audio.loops().count()).is_equal(1)
	var player: AudioStreamPlayer = _audio.loops().player_of(&"k")
	assert_bool(player.playing).is_true()
	assert_str(player.bus).is_equal("Ambience")
	assert_float(_audio.loops().fade_of(&"k")).is_equal(0.0)
	_audio.advance(AudioLoops.FADE_IN_S + 0.1)
	assert_float(_audio.loops().fade_of(&"k")).is_equal(1.0)
	assert_float(player.volume_db).is_equal_approx(0.0, 0.01)


func test_loop_volume_pitch_and_stop_with_fade() -> void:
	_audio.start_loop(&"test_loop", &"k")
	_audio.advance(1.0)
	_audio.set_loop_volume(&"k", 0.5)
	_audio.set_loop_pitch(&"k", 1.25)
	var player: AudioStreamPlayer = _audio.loops().player_of(&"k")
	assert_float(player.volume_db).is_equal_approx(linear_to_db(0.5), 0.01)
	assert_float(player.pitch_scale).is_equal(1.25)
	_audio.stop_loop(&"k", 1.0)
	assert_bool(_audio.is_loop_running(&"k")).is_true()
	_audio.advance(0.5)
	assert_bool(_audio.is_loop_running(&"k")).is_true()
	_audio.advance(0.6)
	assert_bool(_audio.is_loop_running(&"k")).is_false()


func test_stop_loop_without_fade_is_immediate() -> void:
	_audio.start_loop(&"test_loop", &"k")
	_audio.stop_loop(&"k", 0.0)
	assert_bool(_audio.is_loop_running(&"k")).is_false()
	_audio.stop_loop(&"nothing", 1.0)


func test_stops_on_pause_loop_fades_out_and_back_with_the_sim() -> void:
	var simulation: Simulation = _simulation()
	_audio.bind_simulation(simulation)
	simulation.state.clock.mode = ClockState.Mode.RUNNING
	_audio.start_loop(&"test_loop_pausing", &"build")
	_audio.start_loop(&"test_loop", &"hum")
	_audio.advance(1.0)
	assert_float(_audio.loops().fade_of(&"build")).is_equal(1.0)
	simulation.state.clock.mode = ClockState.Mode.PAUSED
	_audio.advance(AudioLoops.PAUSE_FADE_S + 0.1)
	assert_float(_audio.loops().fade_of(&"build")).is_equal(0.0)
	assert_bool(_audio.loops().player_of(&"build").stream_paused).is_true()
	assert_float(_audio.loops().fade_of(&"hum")).is_equal(1.0)
	simulation.state.clock.mode = ClockState.Mode.RUNNING
	_audio.advance(AudioLoops.FADE_IN_S + 0.1)
	assert_float(_audio.loops().fade_of(&"build")).is_equal(1.0)
	assert_bool(_audio.loops().player_of(&"build").stream_paused).is_false()
