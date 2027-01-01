## The pause menu: Esc opens it only when nothing else takes Esc, it holds the clock and
## Resume restores it (a paused game stays paused), save and load through it, confirms, and
## quick save still works.
## Bible: docs/bible/technical-architecture.md#save-and-load (M4.6-02)
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null
var _saves: String = ""


func before_test() -> void:
	_saves = SaveService.saves_dir
	SaveService.saves_dir = "user://test_pause_%d" % Time.get_ticks_usec()
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 21
	ClassicStart.use_in_shell()
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()
	var dir: DirAccess = DirAccess.open(SaveService.saves_dir)
	if dir != null:
		for file_name: String in dir.get_files():
			DirAccess.remove_absolute(SaveService.saves_dir.path_join(file_name))
	DirAccess.remove_absolute(SaveService.saves_dir)
	SaveService.saves_dir = _saves


func test_esc_opens_holds_and_resume_restores_the_speed() -> void:
	SimClock.resume()
	assert_bool(SimClock.is_running()).is_true()
	await _runner.simulate_action_pressed(&"pause_menu")
	var menu: PauseMenu = _shell.pause_menu
	assert_bool(menu.is_open()).is_true()
	assert_bool(SimClock.is_running()).is_false()
	menu.resume_button.pressed.emit()
	assert_bool(menu.is_open()).is_false()
	assert_bool(SimClock.is_running()).is_true()


func test_a_paused_game_stays_paused() -> void:
	SimClock.pause()
	_shell.pause_menu.open()
	_shell.pause_menu.close()
	assert_bool(SimClock.is_running()).is_false()


## Owner playtest 2027-01-01: the portal view already held the clock, so the menu stopped
## nothing there. The menu stops everything under it and gives the view back as it was.
func test_the_menu_freezes_a_view_that_already_holds_the_clock() -> void:
	SimClock.resume()
	SimClock.hold(PortalView.HOLD)
	var clock: ClockState = SimClock.simulation.state.clock
	assert_bool(_shell.view_switcher.can_process()).is_true()
	_shell.pause_menu.open()
	assert_bool(_shell.view_switcher.can_process()).is_false()
	assert_bool(_shell.pause_menu.can_process()).is_true()
	_shell.pause_menu.close()
	assert_bool(_shell.view_switcher.can_process()).is_true()
	assert_array(clock.holds).is_equal([PortalView.HOLD])
	assert_int(clock.mode_after_hold).is_equal(ClockState.Mode.RUNNING)


## Presses [param action] through the window only: the runner also hands its events to the scene's
## root, which a frozen shell would never get.
func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_shell.get_viewport().push_input(event)


func test_esc_closes_the_menu_and_leaving_it_open_never_keeps_the_tree_frozen() -> void:
	_press(&"pause_menu")
	assert_bool(get_tree().paused).is_true()
	_press(&"pause_menu")
	assert_bool(_shell.pause_menu.is_open()).is_false()
	assert_bool(get_tree().paused).is_false()
	_shell.pause_menu.open()
	_shell.free()
	assert_bool(get_tree().paused).is_false()


func test_the_quick_save_key_works_in_the_menu() -> void:
	_shell.pause_menu.open()
	_press(&"quick_save")
	assert_bool(FileAccess.file_exists(SaveService.slot_path(PauseMenu.QUICK_SLOT))).is_true()
	assert_bool(_shell.pause_menu.is_open()).is_true()


func test_esc_backs_out_of_a_list_before_closing() -> void:
	var menu: PauseMenu = _shell.pause_menu
	menu.open()
	menu.save_button.pressed.emit()
	assert_bool(menu.slots.visible).is_true()
	menu.back()
	assert_bool(menu.slots.visible).is_false()
	assert_bool(menu.is_open()).is_true()
	menu.back()
	assert_bool(menu.is_open()).is_false()


func test_save_and_load_through_the_menu_with_confirms() -> void:
	var menu: PauseMenu = _shell.pause_menu
	menu.open()
	menu.save_button.pressed.emit()
	menu.slots.name_field.text = "my_game"
	menu.slots.save_new()
	assert_bool(FileAccess.file_exists(SaveService.slot_path(&"my_game"))).is_true()
	menu.save_button.pressed.emit()
	menu.slots.choose(&"my_game")
	assert_str(menu.slots.note.text).is_not_empty()
	SimClock.step_ticks(30)
	SimClock.simulation.state.budget.funds_k = 1
	menu.load_button.pressed.emit()
	menu.slots.choose(&"my_game")
	assert_bool(menu.question.visible).is_true()
	menu.yes_button.pressed.emit()
	assert_int(SimClock.simulation.state.budget.funds_k).is_not_equal(1)


## A save made in the menu remembers the menu's hold; loaded, the clock runs again.
func test_a_save_from_the_menu_loads_with_a_running_clock() -> void:
	SimClock.resume()
	var menu: PauseMenu = _shell.pause_menu
	menu.open()
	menu.save_button.pressed.emit()
	menu.slots.name_field.text = "held"
	menu.slots.save_new()
	menu.close()
	_shell.load_slot(&"held")
	assert_array(SimClock.simulation.state.clock.holds).is_empty()
	SimClock.resume()
	assert_int(SimClock.advance_by_seconds(5.0)).is_greater(0)


func test_bad_names_and_broken_slots() -> void:
	var menu: PauseMenu = _shell.pause_menu
	menu.open()
	menu.save_button.pressed.emit()
	menu.slots.name_field.text = "bad name!"
	menu.slots.save_new()
	assert_bool(FileAccess.file_exists(SaveService.slot_path(&"bad name!"))).is_false()
	DirAccess.make_dir_recursive_absolute(SaveService.saves_dir)
	var file := FileAccess.open(SaveService.slot_path(&"broken"), FileAccess.WRITE)
	file.store_string("{oops")
	file.close()
	menu.slots.show_mode(SlotList.Mode.LOAD)
	var row: Button = menu.slots.rows()[0]
	assert_bool(row.disabled).is_true()
	assert_str(row.text).contains("broken")


func test_main_menu_and_quit_ask_first_and_quick_save_works() -> void:
	var menu: PauseMenu = _shell.pause_menu
	menu.open()
	menu.menu_button.pressed.emit()
	assert_bool(menu.question.visible).is_true()
	menu.back()
	menu.close()
	_shell.quick_save()
	assert_bool(FileAccess.file_exists(SaveService.slot_path(ShellScript.QUICK_SLOT))).is_true()


## Owner playtest 2026-12-10: the settings live on Gameplay, Graphics and Sound pages; Back
## and Esc return to the main keys.
func test_settings_pages_open_and_back_out() -> void:
	var menu: PauseMenu = _shell.pause_menu
	menu.open()
	assert_bool(menu.graphics.is_visible_in_tree()).is_false()
	assert_bool(menu.failure_toggle.is_visible_in_tree()).is_false()
	menu.graphics_button.pressed.emit()
	assert_str(String(menu.shown_page())).is_equal("graphics")
	assert_bool(menu.graphics.is_visible_in_tree()).is_true()
	assert_bool(menu.resume_button.is_visible_in_tree()).is_false()
	menu.back()
	assert_str(String(menu.shown_page())).is_equal("")
	assert_bool(menu.resume_button.is_visible_in_tree()).is_true()
	assert_bool(menu.is_open()).is_true()
	menu.gameplay_button.pressed.emit()
	assert_bool(menu.failure_toggle.is_visible_in_tree()).is_true()
	assert_bool(menu.language.is_visible_in_tree()).is_true()
	menu.sound_button.pressed.emit()
	assert_bool(menu.audio.is_visible_in_tree()).is_true()
	assert_bool(menu.failure_toggle.is_visible_in_tree()).is_false()
	menu.back()
	menu.back()
	assert_bool(menu.is_open()).is_false()


## The language keys switch the game's text and save the choice; System follows the OS.
func test_language_keys_switch_the_locale() -> void:
	var before: String = str(Settings.get_value(&"gameplay", &"language"))
	var locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale(OS.get_locale())
	var system: String = TranslationServer.get_locale()
	var menu: PauseMenu = _shell.pause_menu
	menu.open()
	menu.gameplay_button.pressed.emit()
	menu.language.choose("pt_BR")
	assert_str(TranslationServer.get_locale()).is_equal("pt_BR")
	assert_str(tr(&"PAUSE_BACK")).is_equal("Voltar")
	assert_str(menu.resume_button.label).is_equal("CONTINUAR")
	assert_str(str(Settings.get_value(&"gameplay", &"language"))).is_equal("pt_BR")
	menu.language.choose("en")
	assert_str(tr(&"PAUSE_BACK")).is_equal("Back")
	assert_str(menu.resume_button.label).is_equal("RESUME")
	menu.language.choose("")
	assert_str(TranslationServer.get_locale()).is_equal(system)
	Settings.set_value(&"gameplay", &"language", before)
	TranslationServer.set_locale(locale)
