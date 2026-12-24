## Tests for the music: the bank, seamless loops from the import's loop offset, which track
## plays on the menu, in a game and in between, the toned-down version without power, and the
## screens that cover the music. Each test builds its own AudioService.
## Design: docs/content/m17-sound.md section 7.
extends GdUnitTestSuite

const TRACKS: Array[StringName] = [&"music_menu", &"music_game", &"music_artefact"]
const FILES: Array[String] = [
	"res://audio/music/menu_theme_1.ogg",
	"res://audio/music/game_theme_1.ogg",
	"res://audio/music/game_theme_quiet_1.ogg",
	"res://audio/music/artefact_theme_1.ogg",
]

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
	for file: String in FILES:
		var stream: AudioStreamOggVorbis = load(file)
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


# --- with and without power


func _plant(is_on: bool) -> RoomState:
	var def := RoomDef.new()
	def.id = &"plant"
	def.power_output_mw = 5.0
	var room := RoomState.new()
	room.id = &"plant_1"
	room.def_id = def.id
	room.powered_on = is_on
	return room


func _start_base(is_on: bool) -> RoomState:
	var game := GameState.new()
	var room: RoomState = _plant(is_on)
	var def := RoomDef.new()
	def.id = room.def_id
	def.power_output_mw = 5.0
	game.room_defs[def.id] = def
	game.base.rooms.append(room)
	_audio.bind_simulation(Simulation.new(game))
	return room


func _layer_db(layer: int) -> float:
	var stream := _audio.loops().player_of(&"music_game").stream as AudioStreamSynchronized
	return stream.get_sync_stream_volume(layer)


func test_the_two_versions_are_the_same_length_and_loop_together() -> void:
	var track: AudioStreamSynchronized = load(_audio.bank.get_entry(&"music_game").takes[0])
	var quiet := track.get_sync_stream(MusicAudioDriver.QUIET_LAYER) as AudioStreamOggVorbis
	var full := track.get_sync_stream(MusicAudioDriver.FULL_LAYER) as AudioStreamOggVorbis
	assert_bool(quiet.loop and full.loop).is_true()
	assert_float(quiet.get_length()).is_equal_approx(full.get_length(), 0.0001)
	assert_float(quiet.loop_offset).is_equal(full.loop_offset)
	# The loop is a whole number of bars, so the bar line stays where the driver counts it.
	var bars: float = (full.get_length() - full.loop_offset) / MusicAudioDriver.BAR_S
	assert_float(bars).is_equal_approx(roundf(bars), 0.001)
	assert_float(fmod(full.loop_offset, MusicAudioDriver.BAR_S)).is_equal_approx(0.0, 0.001)


func test_bar_lines_are_crossed_just_ahead_of_the_beat() -> void:
	assert_bool(MusicAudioDriver.crosses_bar(0.1, 2.2)).is_false()
	assert_bool(MusicAudioDriver.crosses_bar(2.2, 2.35)).is_true()
	assert_bool(MusicAudioDriver.crosses_bar(2.35, 2.45)).is_false()


func test_without_power_the_game_opens_toned_down() -> void:
	_start_base(false)
	_wait_for_music()
	assert_bool(_driver.is_full()).is_false()
	assert_float(_layer_db(MusicAudioDriver.QUIET_LAYER)).is_equal_approx(0.0, 0.01)
	assert_float(_layer_db(MusicAudioDriver.FULL_LAYER)).is_less(-50.0)


func test_with_power_the_game_opens_in_full() -> void:
	_start_base(true)
	_wait_for_music()
	assert_bool(_driver.is_full()).is_true()
	assert_float(_layer_db(MusicAudioDriver.FULL_LAYER)).is_equal_approx(0.0, 0.01)
	assert_float(_layer_db(MusicAudioDriver.QUIET_LAYER)).is_less(-50.0)


func test_power_changes_the_version_on_the_next_bar_only() -> void:
	var room: RoomState = _start_base(false)
	_wait_for_music()
	room.powered_on = true
	_driver._update(0.01)
	assert_bool(_driver.is_full()).is_false()
	_driver._position_s = -MusicAudioDriver.BAR_S  # as if a bar line had just gone by
	_driver._update(MusicAudioDriver.POWER_UP_S)
	assert_bool(_driver.is_full()).is_true()
	assert_float(_layer_db(MusicAudioDriver.FULL_LAYER)).is_equal_approx(0.0, 0.01)


# --- screens that cover the music


func test_the_artefact_screen_brings_its_own_music_and_gives_it_back() -> void:
	_start_game()
	_wait_for_music()
	var game_music: AudioStreamPlayer = _audio.loops().player_of(&"music_game")
	_audio.set_music_cover(self, &"music_artefact")
	assert_bool(_audio.is_loop_running(&"music_artefact")).is_true()
	_driver._update(MusicAudioDriver.COVER_FADE_S)
	_audio.advance(0.5)
	assert_float(game_music.volume_db).is_less(-60.0)
	_audio.set_music_cover(self, &"")
	_driver._update(MusicAudioDriver.COVER_FADE_S)
	_audio.advance(MusicAudioDriver.COVER_FADE_S + 0.1)
	assert_bool(_audio.is_loop_running(&"music_artefact")).is_false()
	assert_object(_audio.loops().player_of(&"music_game")).is_same(game_music)
	assert_float(game_music.volume_db).is_greater(-10.0)


func test_silence_wins_over_another_screens_music() -> void:
	_start_game()
	_wait_for_music()
	_audio.set_music_cover(self, &"music_artefact")
	_audio.set_music_cover(_audio, MusicAudioDriver.SILENCE)
	assert_str(_driver.current_cover()).is_equal(MusicAudioDriver.SILENCE)
	_audio.set_music_cover(_audio, &"")
	assert_str(_driver.current_cover()).is_equal("music_artefact")


func test_in_flight_only_the_drone_is_heard() -> void:
	_audio.set_drone_flight(true)
	assert_bool(_audio.is_loop_running(AudioService.DRONE_KEY)).is_true()
	assert_bool(AudioBuses.is_muted(AudioBuses.WORLD)).is_true()
	assert_bool(AudioBuses.is_muted(AudioBuses.AMBIENCE)).is_true()
	assert_bool(AudioBuses.is_muted(AudioBuses.EFFECTS)).is_false()
	_audio.cut_drone_flight()
	assert_bool(_audio.is_loop_running(AudioService.DRONE_KEY)).is_false()
	_audio.set_drone_flight(false)
	assert_bool(AudioBuses.is_muted(AudioBuses.WORLD)).is_false()
	assert_bool(AudioBuses.is_muted(AudioBuses.AMBIENCE)).is_false()
