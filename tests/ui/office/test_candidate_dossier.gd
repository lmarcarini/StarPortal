## The candidate files and dossier on the Office desk (owner, 2026-12-16): the blotter counts
## the files, a click opens the dossier on the first, its tabs move between candidates, HIRE
## files the person onto the roster and REJECT sends them away (the next file opens), a
## refused HIRE is off and says why, DESK closes it, and the wire's REVIEW opens it.
## Bible: docs/content/interface-reference.md section 10
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null


func before_test() -> void:
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 8
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()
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


func test_the_blotter_shows_the_top_file_and_opens_the_first() -> void:
	var candidates: Array[CandidateState] = _state().recruitment.candidates
	_desk().refresh()
	var spot: DeskSpot = _desk().desk.spot(&"Files")
	assert_bool(spot.disabled).is_false()
	assert_str(spot.detail).contains(str(candidates.size()))
	spot.pressed.emit()
	assert_bool(_desk().dossier.visible).is_true()
	assert_bool(_desk().desk.visible).is_false()
	assert_str(String(_desk().dossier.get_current())).is_equal(String(candidates[0].id))
	assert_int(_desk().dossier.get_tabs().size()).is_equal(candidates.size())
	_desk().dossier.get_tabs()[2].pressed.emit()
	assert_str(String(_desk().dossier.get_current())).is_equal(String(candidates[2].id))


func test_reject_sends_the_candidate_away_and_opens_the_next() -> void:
	SimClock.pause()
	var first: StringName = _state().recruitment.candidates[0].id
	var second: StringName = _state().recruitment.candidates[1].id
	_desk().open_dossier(first)
	_desk().dossier.reject_stamp.pressed.emit()
	assert_object(_state().recruitment.find_candidate(first)).is_null()
	assert_str(String(_desk().dossier.get_current())).is_equal(String(second))


func test_hire_files_the_person_or_says_why_not() -> void:
	SimClock.pause()
	var first: CandidateState = _state().recruitment.candidates[0]
	_desk().open_dossier(first.id)
	var error: StringName = RecruitmentRules.hire_error(_state(), first.id)
	assert_bool(_desk().dossier.hire_stamp.disabled).is_equal(not error.is_empty())
	if not error.is_empty():
		assert_str(_desk().dossier.hire_stamp.tooltip_text).is_not_empty()
		return
	var people: int = _state().staff.people.size()
	_desk().dossier.hire_stamp.pressed.emit()
	assert_int(_state().staff.people.size()).is_equal(people + 1)
	assert_object(_state().recruitment.find_candidate(first.id)).is_null()


func test_desk_closes_and_review_opens_the_dossier() -> void:
	_desk().open_dossier(&"")
	_desk().dossier.desk_key.pressed.emit()
	assert_bool(_desk().dossier.visible).is_false()
	assert_bool(_desk().desk.visible).is_true()
	_shell.view_switcher.show_station(&"gate")
	_shell.open_view(ViewSwitcher.OFFICE, &"candidates")
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("office")
	assert_bool(_desk().dossier.visible).is_true()


func test_the_stamps_words_fit_their_labels_in_every_language() -> void:
	var real: String = TranslationServer.get_locale()
	var room: float = StampPaint.LABEL.size.x - StampPaint.LABEL_PAD * 2.0
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for stamp: StampKey in [_desk().dossier.hire_stamp, _desk().dossier.reject_stamp]:
			var word: String = stamp.tr(stamp.word)
			assert_float(StampPaint.word_style(word, stamp.ink).width(word)).is_less_equal(room)
	TranslationServer.set_locale(real)
