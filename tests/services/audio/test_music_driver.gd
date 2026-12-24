## Tests for the music: the bank, seamless loops from the import's loop offset, and which track
## plays on the menu, in a game and in between. Each test builds its own AudioService.
## Design: docs/content/m17-sound.md section 7.
extends GdUnitTestSuite

const TRACKS: Array[StringName] = [&"music_menu", &"music_game"]

var _audio: AudioService = null
var _driver: MusicAudioDriver = null


func before_test() -> void:
	_audio = AudioService.new()
	_audio.follow_sim_clock = false
	add_child(_audio)
	for driver: AudioDriver in _audio.drivers:
		if driver is MusicAudioDriver:
			_driver = driver


func after_test() -> void:
	_audio.free()
	_audio = null
	_driver = null


func _start_game() -> void:
	_audio.bind_simulation(Simulation.new(GameState.new()))


func _wait_for_music() -> void:
	_driver._update(MusicAudioDriver.GAME_DELAY_S + 0.1)


func test_tracks_are_loops_on_the_music_bus() -> void:
	for id: StringName in TRACKS:
		var entry: SoundEntry = _audio.bank.get_entry(id)
		assert_bool(entry.loop).is_true()
		assert_str(entry.bus).is_equal("Music")
		assert_bool(ResourceLoader.exists(entry.takes[0])).is_true()


func test_tracks_loop_without_a_step() -> void:
	for id: StringName in TRACKS:
		var stream: AudioStreamOggVorbis = load(_audio.bank.get_entry(id).takes[0])
		assert_float(stream.loop_offset).is_greater(5.0)
		var looped: AudioStreamOggVorbis = stream.duplicate()
		looped.loop = true
		var playback: AudioStreamPlayback = looped.instantiate_playback()
		playback.start(stream.get_length() - 1.0)
		var rate: int = int(AudioServer.get_mix_rate())
		var over: PackedVector2Array = playback.mix_audio(1.0, rate * 2)
		playback.start(stream.loop_offset - 1.0)
		var plain: PackedVector2Array = playback.mix_audio(1.0, rate * 2)
		# Across the loop point the track sounds as it does the first time through that place.
		var difference: float = 0.0
		var level: float = 0.0
		for i: int in over.size():
			difference += (over[i] - plain[i]).length_squared()
			level += plain[i].length_squared()
		assert_float(level).is_greater(0.0)
		assert_float(difference / level).is_less(0.02)


func test_the_menu_theme_plays_only_while_the_menu_is_open() -> void:
	assert_str(_driver.current_track()).is_empty()
	_audio.set_menu_open(true)
	assert_str(_driver.current_track()).is_equal("music_menu")
	assert_bool(_audio.is_loop_running(&"music_menu")).is_true()
	_audio.set_menu_open(false)
	assert_str(_driver.current_track()).is_empty()
	_audio.advance(MusicAudioDriver.FADE_OUT_S + 0.1)
	assert_bool(_audio.is_loop_running(&"music_menu")).is_false()


func test_the_games_music_starts_a_moment_after_the_game() -> void:
	_start_game()
	assert_str(_driver.current_track()).is_empty()
	_wait_for_music()
	assert_str(_driver.current_track()).is_equal("music_game")


func test_back_on_the_menu_its_theme_starts_over() -> void:
	_start_game()
	_wait_for_music()
	_audio.set_menu_open(true)
	assert_str(_driver.current_track()).is_equal("music_game")
	_audio.bind_simulation(null)
	assert_str(_driver.current_track()).is_equal("music_menu")
	_audio.advance(0.5)
	assert_bool(_audio.is_loop_running(&"music_game")).is_false()
	assert_bool(_audio.is_loop_running(&"music_menu")).is_true()


func test_loading_another_game_keeps_the_music_going() -> void:
	_start_game()
	_wait_for_music()
	var player: AudioStreamPlayer = _audio.loops().player_of(&"music_game")
	_start_game()
	_wait_for_music()
	assert_object(_audio.loops().player_of(&"music_game")).is_same(player)
