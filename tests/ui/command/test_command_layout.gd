## The Finances folder in the shell: opened from the top bar, lying on the Office desk, with
## the requests on the desk's board instead.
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


## The top bar's funds open Finances; a request running out of time opens the desk's board.
func test_funds_open_finances_and_a_request_alert_opens_the_board() -> void:
	_shell.frame.money_label.pressed.emit()
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("command")
	assert_bool(_command().get_board().is_visible_in_tree()).is_true()
	var state: GameState = StoryFixture.state()
	var record := RequestRecord.new()
	record.state = RequestRecord.RequestState.ACTIVE
	record.deadline_tick = state.clock.tick + 1
	state.requests.items.append(record)
	var due: Array[AlertEntry] = []
	due.assign(
		AlertRules.current(state).filter(
			func(entry: AlertEntry) -> bool: return entry.kind == &"request_due"
		)
	)
	assert_int(due.size()).is_equal(1)
	_shell.open_view(due[0].view_id, due[0].sub_tab)
	var office: OfficeView = _shell.view_switcher.get_view(ViewSwitcher.OFFICE) as OfficeView
	assert_bool(office.board.is_visible_in_tree()).is_true()


## The folder lies on the desk, inside it, with the cabinet beside it, in both languages.
func test_lies_on_the_desk_in_both_languages() -> void:
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		_shell.view_switcher.show_view(ViewSwitcher.COMMAND)
		await _runner.simulate_frames(3)
		var command: CommandView = _command()
		var folder: Rect2 = DeskBackdrop.folder(command.size.x)
		var stack: Rect2 = (command.get_node("%Columns") as Control).get_global_rect()
		assert_float(stack.end.x).is_less_equal(folder.end.x)
		assert_float(stack.end.y).is_less_equal(folder.end.y)
		assert_bool(command.backdrop.desk_key.is_visible_in_tree()).is_true()
		assert_bool(command.backdrop.cabinet.is_visible_in_tree()).is_true()
