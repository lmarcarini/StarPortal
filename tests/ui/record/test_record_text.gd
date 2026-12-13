## Tests for the location record's text (M11-06): each field shows by its state of knowledge
## ("—", "(from photo)", the exact value); threats show the photo's range, then the real level,
## then the reasons once Confirmed; the classification follows the highest known threat; the
## Civilisation section appears only once people are found; the title is the player's name or
## "Unnamed location"; the history lists Drone flights and hails.
## Bible: docs/content/location-record.md section 2 (states), section 3 (threats) and
## section 5 (the record)
extends GdUnitTestSuite

const DialFixture := preload("res://tests/gate/dial_fixture.gd")
const F := WorldReport.Fact
const C := WorldReport.Confidence
const W := DialFixture.OPEN_ID

var _real_locale: String = ""
var _game: GameState = null
var _facts: WorldFacts = null


func before_test() -> void:
	_real_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_game = DialFixture.state()
	WorldProgress.raise_status(_game, W, WorldsState.WorldStatus.LOCKED)
	_facts = WorldFactRules.facts_for_id(_game.galaxy, W)


func after_test() -> void:
	TranslationServer.set_locale(_real_locale)


func _raise(fact: WorldReport.Fact, confidence: WorldReport.Confidence) -> void:
	WorldProgress.raise_fact(_game, WorldProgress.FactChange.create(W, fact, confidence, &"drone"))


func _row(section_title: String, label: String) -> RecordText.Row:
	for section: RecordText.Section in RecordText.sections(_game, W):
		if section.title != section_title:
			continue
		for row: RecordText.Row in section.rows:
			if row.label == label:
				return row
	return null


func _titles() -> PackedStringArray:
	var titles: PackedStringArray = []
	for section: RecordText.Section in RecordText.sections(_game, W):
		titles.append(section.title)
	return titles


## Unknown shows "—" with no note; Estimated the value "(from photo)"; Measured the plain value.
func test_values_follow_the_state_of_knowledge() -> void:
	var climate: String = RecordValues.true_value(_facts, F.CLIMATE)
	assert_str(_row("Scientist findings", "Climate").value).is_equal("—")
	assert_str(_row("Scientist findings", "Climate").note).is_empty()
	assert_int(_row("Scientist findings", "Climate").knowledge).is_equal(C.NONE)
	_raise(F.CLIMATE, C.POOR)
	assert_str(_row("Scientist findings", "Climate").value).is_equal("%s (from photo)" % climate)
	assert_str(_row("Scientist findings", "Climate").note).starts_with("Estimated · Drone ")
	_raise(F.CLIMATE, C.FAIR)
	assert_str(_row("Scientist findings", "Climate").value).is_equal(climate)
	assert_str(_row("Scientist findings", "Climate").note).starts_with("Measured · ")
	assert_int(_row("Scientist findings", "Climate").knowledge).is_equal(C.FAIR)
	_raise(F.MINERALS, C.POOR)
	var minerals: String = RecordValues.true_value(_facts, F.MINERALS)
	assert_str(_row("Scientist findings", "Mineral deposits").value).is_equal(
		"%s (estimated)" % minerals
	)


## Every enum value of the record has words, in both languages.
func test_every_value_has_words() -> void:
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		var facts := WorldFacts.new()
		for climate: int in WorldDef.Climate.size():
			facts.climate = climate as WorldDef.Climate
			assert_bool(RecordValues.true_value(facts, F.CLIMATE).begins_with("RECORD_")).is_false()
		for site: int in WorldDef.RingSite.size():
			facts.ring_site = site as WorldDef.RingSite
			(
				assert_bool(RecordValues.true_value(facts, F.RING_SITE).begins_with("RECORD_"))
				. is_false()
			)
		for fact: WorldReport.Fact in RecordText.FACT_KEYS:
			assert_bool(RecordValues.true_value(facts, fact).begins_with("RECORD_")).is_false()
			var key: StringName = RecordText.FACT_KEYS[fact]
			var label: String = tr(key)
			assert_bool(label.begins_with("RECORD_")).is_false()


## Numbers are worded with their units.
func test_numbers_are_worded() -> void:
	var facts := WorldFacts.new()
	facts.gravity_percent = 92
	facts.day_length_hours = 31
	facts.temperature_coldest_c = -41
	facts.temperature_hottest_c = -12
	assert_str(RecordValues.true_value(facts, F.GRAVITY)).is_equal("0.92 g")
	assert_str(RecordValues.true_value(facts, F.DAY_LENGTH)).is_equal("31 h")
	assert_str(RecordValues.true_value(facts, F.TEMPERATURE_EXTREMES)).is_equal("-41 to -12 °C")


## A threat category: hidden in "Unknown threats: N" while unknown (noise audit), the photo's range
## "(from photo)", the real level when measured, and its reasons once confirmed.
func test_threats_by_state() -> void:
	var category := ThreatRules.Category.ENVIRONMENTAL
	var label: String = tr(ThreatRules.category_key(category))
	assert_object(_row("Threat assessment", label)).is_null()
	var categories: int = RecordThreats.categories(false).size()
	assert_str(_row("Threat assessment", "Unknown threats").value).is_equal(str(categories))
	_raise(F.THREAT_ENVIRONMENTAL, C.POOR)
	assert_str(_row("Threat assessment", "Unknown threats").value).is_equal(str(categories - 1))
	var estimate: PhotoCues.Estimate = RecordThreats.photo_estimate(_game, W, _facts, category)
	var shown: String = _row("Threat assessment", label).value
	if estimate.is_known:
		assert_str(shown).ends_with("(from photo)")
	else:
		assert_str(shown).is_equal("unclear (estimated)")
	_raise(F.THREAT_ENVIRONMENTAL, C.FAIR)
	var level: String = tr(ThreatRules.level_key(ThreatRules.level_of(_facts, category)))
	assert_str(_row("Threat assessment", label).value).is_equal(level)
	assert_str(_row("Threat assessment", label).reasons).is_empty()
	WorldProgress.confirm_category(_game, W, category, &"FIELD_EVENT_THIN_ICE_REASON")
	assert_str(_row("Threat assessment", label).reasons).is_equal(
		tr(&"FIELD_EVENT_THIN_ICE_REASON")
	)


## Unclassified while nothing is known; Green, Amber or Red from the highest known level.
func test_classification() -> void:
	assert_str(RecordThreats.classification(_game, W, _facts)).is_equal("Unclassified")
	for category: ThreatRules.Category in ThreatRules.CHECK_CATEGORIES:
		_raise(WorldProgress.category_fact(category), C.FAIR)
	var expected: StringName = RecordThreats.CLASS_KEYS[ThreatRules.highest_level(_facts)]
	assert_str(RecordThreats.classification(_game, W, _facts)).is_equal(tr(expected))


## No Civilisation section and no Inhabitants threat until a world is Contacted.
func test_civilisation_appears_with_people() -> void:
	assert_bool(_titles().has("Civilisation")).is_false()
	var unknown: String = _row("Threat assessment", "Unknown threats").value
	WorldProgress.raise_status(_game, DialFixture.GUARDED_ID, WorldsState.WorldStatus.CONTACTED)
	assert_bool(_titles().has("Civilisation")).is_true()
	assert_str(_row("Threat assessment", "Unknown threats").value).is_equal(str(int(unknown) + 1))
	assert_object(_row("Civilisation", "Inhabitants")).is_not_null()


## Before anyone is found, a Contact trip's "none found" shows under the Analyst's (M12-02); a
## visited world reads "Visited"; workable minerals have words.
func test_no_inhabitants_and_visited() -> void:
	assert_object(_row("Analyst findings", "Inhabitants")).is_null()
	_raise(F.INHABITANTS, C.GOOD)
	var row: RecordText.Row = _row("Analyst findings", "Inhabitants")
	assert_object(row).is_not_null()
	if _facts.life != WorldDef.Life.PEOPLE:
		assert_str(row.value).is_equal("none found")
	WorldProgress.raise_status(_game, W, WorldsState.WorldStatus.VISITED)
	assert_str(_row("Overview", "Record status").value).is_equal("Visited")
	_raise(F.WORKABLE, C.FAIR)
	var workable: String = _row("Engineer findings", "Minerals workable").value
	assert_bool(workable in ["yes", "no"]).is_true()
	WorldProgress.raise_status(_game, DialFixture.GUARDED_ID, WorldsState.WorldStatus.CONTACTED)
	assert_object(_row("Analyst findings", "Inhabitants")).is_null()


## Sections in order (one per profession, noise audit); the title is the player's name or "Unnamed
## location".
func test_sections_and_title() -> void:
	(
		assert_array(Array(_titles()))
		. is_equal(
			[
				"Overview",
				"Threat assessment",
				"Soldier findings",
				"Engineer findings",
				"Scientist findings",
				"Medic findings",
				"Analyst findings",
				"Expedition history",
			]
		)
	)
	assert_str(RecordText.title(_game, W)).is_equal("Unnamed location")
	_game.worlds.names[W] = "Frost Gate"
	assert_str(RecordText.title(_game, W)).is_equal("Frost Gate")
	assert_str(_row("Overview", "Record status").value).is_equal("Preliminary")


## The history lists the world's Drone flights and unanswered hails as one-line entries, newest
## first (M12-04; trips are test_trip_pages.gd's); "Nothing yet." with none.
func test_history_lists_log_lines() -> void:
	var rows: Array[RecordText.Row] = RecordText.history_rows(_game, W)
	assert_int(rows.size()).is_equal(1)
	assert_str(rows[0].label).is_equal("Nothing yet.")
	_game.operations_log.add(LogEntry.create(10, &"horizon", W))
	_game.operations_log.add(LogEntry.create(15, &"drone", W, {"result": "ok"}))
	_game.operations_log.add(LogEntry.create(20, &"drone", DialFixture.GUARDED_ID))
	_game.operations_log.add(LogEntry.create(30, &"faction", W, {"reason": "no_answer"}))
	_game.operations_log.add(LogEntry.create(40, &"lock", W))
	rows = RecordText.history_rows(_game, W)
	assert_int(rows.size()).is_equal(2)
	var newest: LogEntry = _game.operations_log.entries[3]
	assert_str(rows[0].value).is_equal(ArchiveLogRow.line_for(newest, _game))
	assert_str(rows[1].value).is_equal("Drone flight over Unknown world")
	assert_int(RecordText.discovered_tick(_game, W)).is_equal(10)


## A profession's section folds to "N of M known" and holds its fields; every non-threat field a
## profession fills on a trip is in its own section.
func test_profession_sections_fold_to_a_summary() -> void:
	var scientist: RecordText.Section = RecordText.role_section(_game, W, StartingStaff.SCIENTIST)
	var total: int = RecordText.ROLE_FACTS[StartingStaff.SCIENTIST].size()
	assert_bool(scientist.folds).is_true()
	assert_str(scientist.summary).is_equal("0 of %d known" % total)
	_raise(F.CLIMATE, C.POOR)
	scientist = RecordText.role_section(_game, W, StartingStaff.SCIENTIST)
	assert_str(scientist.summary).is_equal("1 of %d known" % total)
	for role: StringName in ProfessionReturns.FIELDS:
		for fact: WorldReport.Fact in ProfessionReturns.FIELDS[role]:
			if not BringsBackText.is_threat(fact):
				assert_bool(fact in RecordText.ROLE_FACTS[role]).is_true()
