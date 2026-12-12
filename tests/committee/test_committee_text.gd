## Tests for the Committee's words and Log lines: a warning's Log entry and line in English,
## and the warnings shown on the Command board.
## Bible: docs/content/m27-daily-rhythm.md section 5
extends GdUnitTestSuite

var _real_locale: String = ""


func before_test() -> void:
	_real_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_real_locale)


func test_log_line_of_a_warning() -> void:
	var game: GameState = ConstructionFixture.grown()
	game.committee.days_in_red = 14
	var entries: Array[LogEntry] = LogRules.entries_for(
		&"committee_warning", [&"red_days"], game, 5
	)
	assert_int(entries.size()).is_equal(1)
	assert_str(String(entries[0].kind)).is_equal("committee")
	assert_str(CommitteeText.log_line(entries[0].args)).is_equal(
		"14 days in the red. The Committee is concerned."
	)


func test_removed_reasons_give_no_line() -> void:
	assert_str(CommitteeText.log_line({"reason": "commendation", "amount_k": 1000})).is_empty()


func test_board_warns_from_seven_days_in_the_red() -> void:
	var game: GameState = ConstructionFixture.grown()
	game.committee.days_in_red = 6
	assert_array(Array(CommandBoard.warning_lines(game))).is_empty()
	game.committee.days_in_red = 7
	assert_int(CommandBoard.warning_lines(game).size()).is_equal(1)
