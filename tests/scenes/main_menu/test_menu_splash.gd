## The splash over the main menu at start-up: it waits for the menu's world but never long, a
## press ends it, and the window opens on the same picture.
## Bible: docs/bible/art-and-audio.md#ui-and-typography
extends GdUnitTestSuite


func _splash() -> MenuSplash:
	var splash := MenuSplash.new()
	splash.set_process(false)
	add_child(splash)
	splash.set_process(false)
	return splash


func test_it_clears_when_the_menu_is_ready_but_does_not_flash() -> void:
	var splash: MenuSplash = _splash()
	splash.let_go()
	splash.advance(MenuSplash.LEAST * 0.5)
	assert_bool(splash.is_clearing()).is_false()
	splash.advance(MenuSplash.LEAST * 0.6)
	assert_bool(splash.is_clearing()).is_true()
	splash.free()


func test_it_never_waits_longer_than_its_most() -> void:
	var splash: MenuSplash = _splash()
	splash.advance(MenuSplash.MOST - 0.1)
	assert_bool(splash.is_clearing()).is_false()
	splash.advance(0.2)
	assert_bool(splash.is_clearing()).is_true()
	splash.free()


func test_a_press_ends_it_and_the_mouse_moving_does_not() -> void:
	var splash: MenuSplash = _splash()
	splash._input(InputEventMouseMotion.new())
	assert_bool(splash.is_clearing()).is_false()
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.pressed = true
	splash._input(key)
	assert_bool(splash.is_clearing()).is_true()
	splash.free()


func test_the_window_opens_on_a_still_of_it() -> void:
	var path: String = ProjectSettings.get_setting("application/boot_splash/image")
	assert_bool(ResourceLoader.exists(path)).is_true()
	assert_object(ProjectSettings.get_setting("application/boot_splash/bg_color")).is_equal(
		Color.BLACK
	)
