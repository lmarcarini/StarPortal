## The request rail and board on the Office desk (owner, 2026-12-16): accepted requests wait
## in ACCEPTED, issued orders and the ones the player started are IN PROGRESS and hang on the
## rail, closed ones pin the newest two and file the rest; offers and declined requests are
## not on the board. A click or a drag moves a card with WorkOnRequestCommand, which only
## takes an ACTIVE request, and the worked_on mark saves and loads (old saves load without).
## Bible: docs/content/interface-reference.md section 10
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"
const SURVEY: StringName = &"request_survey_hearth"
const RESEARCH: StringName = &"request_kindred_research"
const ORDER: StringName = &"request_first_trip"

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null


func before_test() -> void:
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 8
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()
	SimClock.pause()
	_shell.view_switcher.show_station(&"office")
	_desk().refresh()


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()
	GameStart.reset()


func _desk() -> OfficeView:
	return _shell.view_switcher.get_view(ViewSwitcher.OFFICE) as OfficeView


func _state() -> GameState:
	return SimClock.simulation.state


func _accepted(request: StringName) -> RequestRecord:
	var uid: int = StoryRulesItems.offer_request(_state(), request)
	var record: RequestRecord = RequestRules.find(_state(), uid)
	if record.state == RequestRecord.RequestState.OFFERED:
		RequestRules.accept(_state(), uid)
	return record


func _closed(uid: int, tick: int) -> RequestRecord:
	var record := RequestRecord.new()
	record.uid = uid
	record.request = &"request_closed_%d" % uid
	record.state = RequestRecord.RequestState.FULFILLED
	record.closed_tick = tick
	_state().requests.items.append(record)
	return record


func test_each_request_sits_in_its_column() -> void:
	var survey: RequestRecord = _accepted(SURVEY)
	var order: RequestRecord = _accepted(ORDER)
	var offered: int = StoryRulesItems.offer_request(_state(), RESEARCH)
	var state: GameState = _state()
	assert_str(String(RequestBoardRules.column(state, survey))).is_equal("accepted")
	assert_str(String(RequestBoardRules.column(state, order))).is_equal("in_progress")
	var offer: RequestRecord = RequestRules.find(state, offered)
	assert_str(String(RequestBoardRules.column(state, offer))).is_empty()
	RequestRules.decline(state, offered)
	assert_str(String(RequestBoardRules.column(state, offer))).is_empty()
	survey.worked_on = true
	assert_str(String(RequestBoardRules.column(state, survey))).is_equal("in_progress")
	assert_object(RequestBoardRules.move(state, order, RequestBoardRules.ACCEPTED)).is_null()


func test_closed_pins_the_newest_two_and_files_the_rest() -> void:
	for i: int in 4:
		_closed(900 + i, 10 + i)
	var pinned: Array[RequestRecord] = RequestBoardRules.pinned(_state(), RequestBoardRules.CLOSED)
	assert_int(pinned.size()).is_equal(2)
	assert_int(pinned[0].uid).is_equal(903)
	assert_int(RequestBoardRules.filed(_state())).is_equal(2)
	_desk().open_board()
	var column: BoardColumn = _desk().board.columns[RequestBoardRules.CLOSED]
	assert_int(column.get_cards().size()).is_equal(2)


func test_the_cork_board_opens_the_board_and_a_click_starts_a_request() -> void:
	var survey: RequestRecord = _accepted(SURVEY)
	_desk().refresh()
	assert_int(_desk().desk.get_cards().size()).is_equal(1)
	_desk().desk.spot(&"Board").pressed.emit()
	assert_bool(_desk().board.visible).is_true()
	assert_bool(_desk().desk.visible).is_false()
	var accepted: BoardColumn = _desk().board.columns[RequestBoardRules.ACCEPTED]
	assert_int(accepted.get_cards().size()).is_equal(1)
	accepted.get_cards()[0].pressed.emit()
	assert_bool(survey.worked_on).is_true()
	var progress: BoardColumn = _desk().board.columns[RequestBoardRules.IN_PROGRESS]
	assert_int(progress.get_cards().size()).is_equal(1)
	_desk().board.desk_key.pressed.emit()
	assert_bool(_desk().board.visible).is_false()
	assert_bool(_desk().desk.visible).is_true()
	assert_int(_desk().desk.get_cards().size()).is_equal(1)


func test_a_card_dragged_back_returns_to_accepted() -> void:
	var survey: RequestRecord = _accepted(SURVEY)
	survey.worked_on = true
	_desk().open_board()
	var accepted: BoardColumn = _desk().board.columns[RequestBoardRules.ACCEPTED]
	var card: RequestCard = _desk().board.columns[RequestBoardRules.IN_PROGRESS].get_cards()[0]
	assert_bool(card.draggable).is_true()
	assert_bool(accepted.accepts({RequestCard.DRAG_KEY: survey.uid})).is_true()
	accepted.take({RequestCard.DRAG_KEY: survey.uid})
	assert_bool(survey.worked_on).is_false()


func test_an_order_hangs_on_the_desk_and_cannot_be_dragged() -> void:
	_accepted(ORDER)
	_desk().refresh()
	assert_int(_desk().desk.get_cards().size()).is_equal(1)
	assert_bool(_desk().desk.get_cards()[0].is_order()).is_true()
	_desk().open_board()
	var card: RequestCard = _desk().board.columns[RequestBoardRules.IN_PROGRESS].get_cards()[0]
	assert_bool(card.draggable).is_false()


func test_work_on_takes_only_an_active_request_and_saves() -> void:
	var offered: int = StoryRulesItems.offer_request(_state(), SURVEY)
	var command := WorkOnRequestCommand.create(offered, true)
	assert_str(String(command.validate(_state()).error_code)).is_equal("not_active")
	var missing := WorkOnRequestCommand.create(9999, true)
	assert_str(String(missing.validate(_state()).error_code)).is_equal("no_such_request")
	RequestRules.accept(_state(), offered)
	assert_bool(command.validate(_state()).is_ok).is_true()
	command.apply(_state())
	var saved: Dictionary = RequestRules.find(_state(), offered).to_dict()
	assert_array(RequestRecord.validate_dict(saved)).is_empty()
	assert_bool(RequestRecord.from_dict(saved).worked_on).is_true()
	saved.erase(RequestRecord.WORKED_ON_KEY)
	assert_array(RequestRecord.validate_dict(saved)).is_empty()
	assert_bool(RequestRecord.from_dict(saved).worked_on).is_false()


## The title of an order wraps clear of its red corner, and long words are cut, not spilled.
func test_a_title_keeps_clear_of_the_order_corner() -> void:
	_accepted(ORDER)
	_accepted(SURVEY).worked_on = true
	var real_locale: String = TranslationServer.get_locale()
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		_desk().open_board()
		var column: BoardColumn = _desk().board.columns[RequestBoardRules.IN_PROGRESS]
		assert_int(column.get_cards().size()).is_equal(2)
		for card: RequestCard in column.get_cards():
			var room: float = RequestCard.SIZE.x - (74.0 if card.is_order() else 28.0)
			var style: RefText = RefText.make(RefText.LABEL, 22, DeskPaint.INK, 1.0)
			for line: String in card.get_lines():
				assert_float(style.width(line)).is_less_equal(room)
	TranslationServer.set_locale(real_locale)
