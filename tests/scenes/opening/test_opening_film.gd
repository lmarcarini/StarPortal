## The opening video: the words over it come and go at their times, one press only shows how to
## skip and the second skips, it ends once, and New game goes through it.
## Bible: docs/bible/art-and-audio.md#drone-feed-and-cutscenes
extends GdUnitTestSuite

const SCENE: String = "res://src/scenes/opening/opening_film.tscn"

var _ends: int = 0


func before_test() -> void:
	_ends = 0


func _film() -> OpeningFilm:
	var film := (load(SCENE) as PackedScene).instantiate() as OpeningFilm
	film.changes_scene = false
	film.finished.connect(func() -> void: _ends += 1)
	add_child(film)
	return film


func test_the_video_is_there_and_as_long_as_its_words() -> void:
	var film: OpeningFilm = _film()
	assert_object(film.player.stream).is_not_null()
	assert_float(film.player.get_stream_length()).is_greater(OpeningCues.TITLE_SPAN.y)
	film.free()


func test_captions_follow_the_time() -> void:
	assert_str(String(OpeningCues.caption_at(0.0))).is_empty()
	assert_str(String(OpeningCues.caption_at(3.0))).is_equal("OPENING_THEN")
	assert_str(String(OpeningCues.caption_at(20.0))).is_empty()
	assert_str(String(OpeningCues.caption_at(41.5))).is_equal("OPENING_NOW")
	assert_float(OpeningCues.alpha_in(Vector2(1.0, 5.0), 3.0)).is_equal(1.0)
	assert_float(OpeningCues.alpha_in(Vector2(1.0, 5.0), 6.0)).is_equal(0.0)


func test_every_line_has_its_words_in_both_languages() -> void:
	var was: String = TranslationServer.get_locale()
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for key: StringName in [&"OPENING_THEN", &"OPENING_NOW", &"OPENING_SKIP"]:
			assert_str(tr(key)).is_not_equal(String(key))
	TranslationServer.set_locale(was)


func test_the_first_press_shows_the_hint_and_the_second_skips() -> void:
	var film: OpeningFilm = _film()
	assert_bool(film.is_hint_up()).is_false()
	film.press()
	assert_bool(film.is_hint_up()).is_true()
	assert_int(_ends).is_equal(0)
	film.press()
	assert_int(_ends).is_equal(1)
	film.finish()
	assert_int(_ends).is_equal(1)
	film.free()


func test_the_mouse_moving_or_a_key_let_go_is_not_a_press() -> void:
	assert_bool(OpeningFilm._is_press(InputEventMouseMotion.new())).is_false()
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	assert_bool(OpeningFilm._is_press(key)).is_false()
	key.pressed = true
	assert_bool(OpeningFilm._is_press(key)).is_true()
	key.echo = true
	assert_bool(OpeningFilm._is_press(key)).is_false()


func test_new_game_goes_through_the_film() -> void:
	assert_bool(ResourceLoader.exists(MainMenu.OPENING_SCENE)).is_true()
	assert_str(MainMenu.OPENING_SCENE).is_equal(SCENE)
