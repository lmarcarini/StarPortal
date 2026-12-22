## The Finances folder in the shell: Finances and Requests as divider tabs, opened by id from the
## top bar and alerts, lying on the Office desk.
## Bible: docs/content/interface-reference.md section 10
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null
var _locale: String = ""


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 13
	ClassicStart.use_in_shell()
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()


func after_test() -> void:
	TranslationServer.set_locale(_locale)
	if is_instance_valid(_shell):
		_shell.free()


func _command() -> CommandView:
	return _shell.view_switcher.get_view(ViewSwitcher.COMMAND) as CommandView


func test_sub_tabs_by_id() -> void:
	var command: CommandView = _command()
	_shell.view_switcher.show_view(ViewSwitcher.COMMAND)
	command.show_sub_tab(CommandView.REQUESTS_ID)
	assert_bool(command.get_requests().visible).is_true()
	assert_bool(command.get_board().is_visible_in_tree()).is_false()
	command.show_sub_tab(CommandView.FINANCES_ID)
	assert_bool(command.get_board().is_visible_in_tree()).is_true()
	assert_bool(command.get_panel().is_visible_in_tree()).is_true()


func test_top_bar_funds_open_finances_and_request_alerts_open_requests() -> void:
	_command().show_sub_tab(CommandView.REQUESTS_ID)
	_shell.frame.money_label.pressed.emit()
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("command")
	assert_bool(_command().get_board().is_visible_in_tree()).is_true()
	_shell.open_view(ViewSwitcher.COMMAND, &"requests")
	assert_bool(_command().get_requests().visible).is_true()


## The folder lies on the desk, inside it, with the cabinet beside it, in both languages.
func test_lies_on_the_desk_in_both_languages() -> void:
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		_shell.view_switcher.show_view(ViewSwitcher.COMMAND)
		await _runner.simulate_frames(3)
		var command: CommandView = _command()
		var folder: Rect2 = DeskBackdrop.folder(command.size.x)
		var stack: Rect2 = (command.get_node("%Stack") as Control).get_global_rect()
		assert_float(stack.end.x).is_less_equal(folder.end.x)
		assert_float(stack.end.y).is_less_equal(folder.end.y)
		assert_bool(command.backdrop.desk_key.is_visible_in_tree()).is_true()
		assert_bool(command.backdrop.cabinet.is_visible_in_tree()).is_true()
