## Tests for the ambience beds (M17-07): the bank, seamless loops, and the driver's view and
## depth logic. Each test builds its own AudioService (not the autoload).
## Design: docs/content/m17-sound.md section 4.
extends GdUnitTestSuite

const BEDS: Array[StringName] = [&"amb_gate_hall", &"amb_base", &"amb_base_deep", &"amb_office"]
const SEAM_MS: float = 50.0

var _audio: AudioService = null
var _driver: AmbienceAudioDriver = null


func before_test() -> void:
	_audio = AudioService.new()
	_audio.follow_sim_clock = false
	add_child(_audio)
	for driver: AudioDriver in _audio.drivers:
		if driver is AmbienceAudioDriver:
			_driver = driver


func after_test() -> void:
	_audio.free()
	_audio = null
	_driver = null


func _bind(dug_levels: int = 1) -> Simulation:
	var game := GameState.new()
	game.base.levels.clear()
	for _i: int in range(dug_levels):
		game.base.levels.append(LevelState.new())
	var simulation := Simulation.new(game)
	_audio.bind_simulation(simulation)
	return simulation


func _running(key: StringName) -> bool:
	return _audio.is_loop_running(key)


# --- bank and files


func test_beds_are_loops_on_the_ambience_bus_and_files_exist() -> void:
	var bank: SoundBank = SoundBank.merged()
	for id: StringName in BEDS:
		var entry: SoundEntry = bank.get_entry(id)
		assert_object(entry).is_not_null()
		assert_bool(entry.loop).is_true()
		assert_str(entry.bus).is_equal("Ambience")
		assert_bool(ResourceLoader.exists(entry.takes[0])).is_true()


func test_loops_are_seamless_first_and_last_50ms() -> void:
	var bank: SoundBank = SoundBank.merged()
	for id: StringName in BEDS:
		var stream: AudioStreamOggVorbis = load(bank.get_entry(id).takes[0])
		var length_s: float = stream.get_length()
		assert_float(length_s).is_between(20.0, 30.5)
		var total: int = int(length_s * AudioServer.get_mix_rate())
		var count: int = int(AudioServer.get_mix_rate() * SEAM_MS / 1000.0)
		# Decode one pass and the start of the next, as the looping player plays it.
		var frames: PackedVector2Array = _decode_looped(stream, total + count)
		# The step across the loop point is no bigger than the steps inside the bed.
		var seam_step: float = absf(frames[total].x - frames[total - 1].x)
		var steps: float = _max_step(frames, total - count, total - 1)
		assert_float(seam_step).is_less(steps * 2.0 + 0.002)
		# The first and last 50 ms carry about the same energy (noise cannot match exactly).
		var ratio: float = _rms(frames, total, count) / _rms(frames, total - count, count)
		assert_float(ratio).is_between(0.6, 1.67)


func _decode_looped(stream: AudioStreamOggVorbis, frames: int) -> PackedVector2Array:
	var looped: AudioStreamOggVorbis = stream.duplicate()
	looped.loop = true
	var playback: AudioStreamPlayback = looped.instantiate_playback()
	playback.start()
	return playback.mix_audio(1.0, frames)


func _max_step(frames: PackedVector2Array, from: int, to: int) -> float:
	var biggest: float = 0.0
	for index: int in range(from + 1, to):
		biggest = maxf(biggest, absf(frames[index].x - frames[index - 1].x))
	return biggest


func _rms(frames: PackedVector2Array, from: int, count: int) -> float:
	var sum: float = 0.0
	for index: int in range(from, from + count):
		sum += frames[index].x * frames[index].x
	return sqrt(sum / count)


# --- driver


func test_pure_mapping_of_views_and_depth() -> void:
	assert_str(AmbienceAudioDriver.bed_for_view(&"gate_room")).is_equal("amb_gate_hall")
	assert_str(AmbienceAudioDriver.bed_for_view(&"base")).is_equal("amb_base")
	for view: StringName in [&"research", &"command", &"archive", &"personnel"]:
		assert_str(AmbienceAudioDriver.bed_for_view(view)).is_equal("amb_office")
	assert_str(AmbienceAudioDriver.bed_for_view(&"")).is_equal("")
	assert_float(AmbienceAudioDriver.deep_volume(1)).is_equal(0.0)
	assert_float(AmbienceAudioDriver.deep_volume(2)).is_greater(0.0)
	assert_float(AmbienceAudioDriver.deep_volume(3)).is_greater(AmbienceAudioDriver.deep_volume(2))
	assert_float(AmbienceAudioDriver.deep_volume(9)).is_equal(1.0)


func test_main_menu_is_silent_even_after_a_view_change() -> void:
	_audio.set_view(&"gate_room")
	assert_str(_driver.current_bed()).is_equal("")
	assert_int(_audio.loops().count()).is_equal(0)


func test_binding_starts_the_bed_of_the_current_view() -> void:
	_audio.set_view(&"gate_room")
	_bind()
	assert_str(_driver.current_bed()).is_equal("amb_gate_hall")
	assert_bool(_running(&"amb_gate_hall")).is_true()


func test_view_change_crossfades_to_the_right_bed() -> void:
	_bind()
	_audio.set_view(&"gate_room")
	_audio.advance(2.0)
	_audio.set_view(&"base")
	assert_str(_driver.current_bed()).is_equal("amb_base")
	assert_bool(_running(&"amb_base")).is_true()
	assert_bool(_running(&"amb_gate_hall")).is_true()
	_audio.advance(0.75)
	assert_float(_audio.loops().fade_of(&"amb_gate_hall")).is_between(0.01, 0.99)
	assert_float(_audio.loops().fade_of(&"amb_base")).is_equal(1.0)
	_audio.advance(1.0)
	assert_bool(_running(&"amb_gate_hall")).is_false()
	_audio.set_view(&"command")
	assert_str(_driver.current_bed()).is_equal("amb_office")
	assert_bool(_audio.loops().player_of(&"amb_office") != null).is_true()


func test_other_views_of_the_same_bed_do_not_restart_it() -> void:
	_bind()
	_audio.set_view(&"command")
	_audio.advance(1.0)
	var player: AudioStreamPlayer = _audio.loops().player_of(&"amb_office")
	_audio.set_view(&"archive")
	assert_object(_audio.loops().player_of(&"amb_office")).is_same(player)
	assert_int(_audio.loops().count()).is_equal(1)


func test_deep_layer_follows_depth_in_the_base_view_only() -> void:
	var simulation: Simulation = _bind(1)
	_audio.set_view(&"base")
	assert_bool(_driver.is_deep_layer_on()).is_false()
	simulation.state.base.levels.append(LevelState.new())
	simulation.state.base.levels.append(LevelState.new())
	_driver._process(0.016)
	assert_int(_driver.dug_levels()).is_equal(3)
	assert_bool(_driver.is_deep_layer_on()).is_true()
	_audio.advance(1.0)
	assert_float(_audio.loops().player_of(&"amb_deep").volume_db).is_greater(-40.0)
	_audio.set_view(&"gate_room")
	_audio.advance(2.0)
	assert_bool(_driver.is_deep_layer_on()).is_false()
	_audio.set_view(&"base")
	assert_bool(_driver.is_deep_layer_on()).is_true()


func test_a_level_still_being_dug_does_not_count() -> void:
	var simulation: Simulation = _bind(2)
	var digging := LevelState.new()
	digging.dig_ticks_left = 50
	simulation.state.base.levels.append(digging)
	_audio.set_view(&"base")
	assert_int(_driver.dug_levels()).is_equal(2)


func test_returning_to_the_menu_clears_the_driver() -> void:
	_bind()
	_audio.set_view(&"base")
	_audio.bind_simulation(null)
	_audio.advance(1.0)
	assert_str(_driver.current_bed()).is_equal("")
	assert_int(_audio.loops().count()).is_equal(0)
