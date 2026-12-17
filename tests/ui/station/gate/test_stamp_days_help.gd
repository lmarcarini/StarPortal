## Tests for StampDaysHelp (owner playtest 2026-12-17): the stamp's card says where the field
## days come from, with the long stay and every purpose's days.
extends GdUnitTestSuite


func test_it_names_the_purpose_and_its_days() -> void:
	var text: String = StampDaysHelp.text(ExpeditionState.Purpose.SCIENTIFIC, false)
	assert_str(text).contains("2")
	assert_str(text).contains(StampDaysHelp.table())


func test_a_long_stay_adds_its_doubled_days() -> void:
	var short: String = StampDaysHelp.text(ExpeditionState.Purpose.SURVEY, false)
	var long: String = StampDaysHelp.text(ExpeditionState.Purpose.SURVEY, true)
	assert_int(long.split("\n").size()).is_equal(short.split("\n").size() + 1)


func test_the_table_lists_every_purpose() -> void:
	var parts: PackedStringArray = StampDaysHelp.table().split(" · ")
	assert_int(parts.size()).is_equal(ExpeditionState.PURPOSE_DAYS.size() - 1)


func test_no_leader_explains_the_rule() -> void:
	var text: String = StampDaysHelp.text(ExpeditionState.Purpose.NONE, false)
	assert_str(text).is_equal(TranslationServer.translate(&"STATION_DAYS_HELP_NONE"))
