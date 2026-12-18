## Tests for StampDaysHelp (owner playtest 2026-12-17): the stamp's card says where the field
## days come from, with every purpose's days.
extends GdUnitTestSuite


func test_it_names_the_purpose_and_its_days() -> void:
	var text: String = StampDaysHelp.text(ExpeditionState.Purpose.SCIENTIFIC)
	assert_str(text).contains("2")
	assert_str(text).contains(StampDaysHelp.table())


func test_the_table_lists_every_purpose() -> void:
	var parts: PackedStringArray = StampDaysHelp.table().split(" · ")
	assert_int(parts.size()).is_equal(ExpeditionState.PURPOSE_DAYS.size() - 1)


func test_no_leader_explains_the_rule() -> void:
	var text: String = StampDaysHelp.text(ExpeditionState.Purpose.NONE)
	assert_str(text).is_equal(TranslationServer.translate(&"STATION_DAYS_HELP_NONE"))
