## Tests for the location folder's text (M11-06; M18-05): a fact shows only once on file (no
## "(from photo)", no estimates); the field notes group facts by study subject and leave out
## groups with nothing on file; the threat level is unknown until a Survey puts it on file;
## Civilisation appears only once people are found; points of interest list what is on file;
## the title is the player's name or "Unnamed location"; the history lists Drone flights and
## hails.
## Bible: docs/content/m18-simple-record.md section 3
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
	WorldProgress.raise_fact(_game, WorldProgress.FactChange.create(W, fact, confidence, &"team"))


func _titles() -> PackedStringArray:
	var titles: PackedStringArray = []
	for section: RecordText.Section in RecordFolderText.notes(_game, W):
		titles.append(section.title)
	return titles


func _row(section_title: String, label: String) -> RecordText.Row:
	for section: RecordText.Section in RecordFolderText.notes(_game, W):
		if section.title != section_title:
			continue
		for row: RecordText.Row in section.rows:
			if row.label == label:
				return row
	return null


## The objective block shows "—" until a fact is on file (an old photo estimate at POOR does not
## count), then the plain value.
func test_objective_values_need_a_fact_on_file() -> void:
	assert_str(RecordFolderText.biome(_game, W)).is_equal("—")
	assert_str(RecordFolderText.value(_game, W, F.TEMPERATURE)).is_equal("—")
	_raise(F.TEMPERATURE, C.POOR)
	assert_str(RecordFolderText.value(_game, W, F.TEMPERATURE)).is_equal("—")
	_raise(F.TEMPERATURE, C.FAIR)
	var temperature: String = RecordValues.true_value(_facts, F.TEMPERATURE)
	assert_str(RecordFolderText.value(_game, W, F.TEMPERATURE)).is_equal(temperature)
	_raise(F.CLIMATE, C.FAIR)
	assert_str(RecordFolderText.biome(_game, W)).is_not_equal("—")


## The field notes hold only groups with something on file, by study subject, then the history.
func test_notes_group_facts_on_file() -> void:
	assert_array(Array(_titles())).is_equal(["Expedition history"])
	_raise(F.TERRAIN, C.FAIR)
	_raise(F.GRAVITY, C.FAIR)
	_raise(F.WATER, C.POOR)
	assert_array(Array(_titles())).is_equal(["Terrain", "Environment", "Expedition history"])
	var terrain: RecordText.Row = _row("Terrain", "Terrain")
	assert_str(terrain.value).is_equal(RecordValues.true_value(_facts, F.TERRAIN))
	assert_str(terrain.note).contains("1 Jan")


## The threat level is unknown until a Survey puts THREAT on file; then it is the one level.
func test_threat_level_needs_a_survey() -> void:
	assert_int(RecordFolderText.threat_level(_game, W)).is_equal(-1)
	assert_str(RecordFolderText.threat_text(-1)).is_equal("NOT SURVEYED")
	_raise(F.THREAT, C.POOR)
	assert_int(RecordFolderText.threat_level(_game, W)).is_equal(-1)
	_raise(F.THREAT, C.GOOD)
	var level: int = ThreatRules.highest_level(_facts)
	assert_int(RecordFolderText.threat_level(_game, W)).is_equal(level)
	assert_str(RecordFolderText.threat_text(level)).is_equal(
		RecordFolderText.threat_text(level).to_upper()
	)


## No Civilisation group until a world is Contacted and the inhabitants are on file.
func test_civilisation_appears_with_people() -> void:
	_raise(F.INHABITANTS, C.GOOD)
	assert_bool(_titles().has("Civilisation")).is_false()
	WorldProgress.raise_status(_game, DialFixture.GUARDED_ID, WorldsState.WorldStatus.CONTACTED)
	assert_bool(_titles().has("Civilisation")).is_true()


## Points of interest: landmarks, structures and water on file and present; none before.
func test_points_of_interest() -> void:
	assert_array(Array(RecordFolderText.points_of_interest(_game, W))).is_empty()
	for fact: WorldReport.Fact in RecordFolderText.POINTS:
		_raise(fact, C.FAIR)
	for point: String in RecordFolderText.points_of_interest(_game, W):
		assert_bool(point.begins_with("RECORD_")).is_false()


## The title is the player's name or "Unnamed location"; the status line counts trips.
func test_title_and_status() -> void:
	assert_str(RecordText.title(_game, W)).is_equal("Unnamed location")
	_game.worlds.names[W] = "Frost Gate"
	assert_str(RecordText.title(_game, W)).is_equal("Frost Gate")
	assert_str(RecordFolderText.status_line(_game, W)).is_equal("PRELIMINARY")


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
	assert_str(rows[1].value).is_equal("Drone flight over " + LocationName.of(W, _game))
