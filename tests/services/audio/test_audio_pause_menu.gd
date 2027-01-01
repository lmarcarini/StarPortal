## The sounds while the pause menu freezes the game: all stop but the UI's and the music's, and go
## on from the same point; the menu's own previews are heard.
## Design: docs/content/m17-sound.md section 2 (Sim pause)
extends GdUnitTestSuite

var _audio: AudioService = null


func before_test() -> void:
	_audio = AudioService.new()
	_audio.follow_sim_clock = false
	add_child(_audio)


func after_test() -> void:
	get_tree().paused = false
	_audio.free()
	_audio = null


## Owner playtest 2027-01-01: the call and the other noises went on in the menu.
func test_the_pause_menu_stops_every_sound_but_the_ui_and_the_music() -> void:
	_audio.start_loop(&"call_ring_phone", &"ring")
	_audio.start_loop(&"music_game", &"music")
	var voice: AudioStreamPlayer = _audio.play(&"radio_static")
	_audio.advance(1.0)
	var ring: AudioStreamPlayer = _audio.loops().player_of(&"ring")
	get_tree().paused = true
	_audio.advance(1.0)
	assert_bool(ring.stream_paused).is_true()
	assert_bool(voice.stream_paused).is_true()
	assert_bool(_audio.loops().player_of(&"music").stream_paused).is_false()
	assert_bool(_audio.play(&"ui_click").stream_paused).is_false()
	get_tree().paused = false
	assert_bool(ring.stream_paused).is_false()
	assert_bool(voice.stream_paused).is_false()


## Letting go of the VOICE fader plays a phrase, with the menu open.
func test_a_preview_asked_for_in_the_pause_menu_is_heard() -> void:
	get_tree().paused = true
	var preview: AudioStreamPlayer = _audio.play(&"radio_static")
	assert_bool(preview.playing).is_true()
	assert_bool(preview.stream_paused).is_false()


## The game's drivers wait: a ring is neither started nor dropped behind the menu.
func test_only_the_ui_and_music_drivers_run_in_the_pause_menu() -> void:
	get_tree().paused = true
	for driver: AudioDriver in _audio.drivers:
		var runs: bool = driver is UiAudioDriver or driver is MusicAudioDriver
		assert_bool(driver.can_process()).is_equal(runs)
