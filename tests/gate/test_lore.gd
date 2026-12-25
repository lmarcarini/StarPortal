## Tests for lore findings (M13-06, LoreRules): a world's lore list says which profession, purpose
## or the Drone uncovers each entry; a returning team, a purpose and a Drone photo reveal them once;
## they show under the Analyst's findings, pay as a historical discovery when reported, and save
## (optionally). Also checks the authored Act 1 lore: every entry has a finder, en and pt_BR text,
## and never names another location.
## Bible: docs/content/act1-locations.md section 4 (Lore, found by)
extends GdUnitTestSuite

const DialFixture := preload("res://tests/gate/dial_fixture.gd")
const W := DialFixture.OPEN_ID
const WORLDS_DIR: String = "res://data/gate/worlds"

var _game: GameState = null
var _real_locale: String = ""


func before_test() -> void:
	_real_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_game = DialFixture.state()
	var facts: WorldFacts = WorldFactRules.derive(W, false)
	facts.lore = [
		_entry(&"by_analyst", &"LORE_SILL", [StartingStaff.ANALYST]),
		_entry(&"by_survey", &"LORE_LINTEL", [ExpeditionState.Purpose.SURVEY]),
		_entry(&"by_drone", &"LORE_CROWN", [true]),
	]
	_game.galaxy.get_world(W).authored_facts = facts
	WorldProgress.raise_status(_game, W, WorldsState.WorldStatus.LOCKED)
	_game.events.drain()


func after_test() -> void:
	TranslationServer.set_locale(_real_locale)


func _entry(id: StringName, key: StringName, finders: Array) -> WorldLoreDef:
	var entry := WorldLoreDef.new()
	entry.id = id
	entry.text_key = key
	for finder: Variant in finders:
		if finder is bool:
			entry.by_drone = finder
		elif finder is int:
			entry.purposes.append(finder)
		else:
			entry.roles.append(finder)
	return entry


func _person(role: StringName) -> PersonState:
	var person := PersonState.new()
	person.name = "Test " + String(role)
	person.role = role
	person.skill = 3
	_game.staff.add_person(person)
	return person


func test_a_role_reveals_only_its_entries_once() -> void:
	assert_array(LoreRules.reveal_role(_game, W, StartingStaff.SOLDIER)).is_empty()
	var found: Array[StringName] = LoreRules.reveal_role(_game, W, StartingStaff.ANALYST)
	assert_array(found).contains_exactly([&"by_analyst"])
	assert_array(LoreRules.reveal_role(_game, W, StartingStaff.ANALYST)).is_empty()
	assert_bool(_game.worlds.lore.is_known(W, &"by_analyst")).is_true()
	assert_bool(_game.worlds.lore.is_known(W, &"by_drone")).is_false()
	var events: Array = _game.events.drain().filter(func(e: Variant) -> bool: return e != null)
	assert_int(events.size()).is_greater(0)


func test_a_returning_team_reveals_by_member_profession() -> void:
	var found: Array[StringName] = []
	ProfessionReturns.fill(_game, W, [_person(StartingStaff.ENGINEER)], found)
	assert_bool(_game.worlds.lore.is_known(W, &"by_analyst")).is_false()
	ProfessionReturns.fill(_game, W, [_person(StartingStaff.ANALYST)], found)
	assert_bool(_game.worlds.lore.is_known(W, &"by_analyst")).is_true()
	assert_array(found).contains([ProfessionReturns.FOUND_LORE])


func test_a_purpose_reveals_its_entries() -> void:
	var found: Array[StringName] = []
	PurposeReturns.confirm(_game, W, ExpeditionState.Purpose.SCIENTIFIC, found)
	assert_bool(_game.worlds.lore.is_known(W, &"by_survey")).is_false()
	PurposeReturns.confirm(_game, W, ExpeditionState.Purpose.SURVEY, found)
	assert_bool(_game.worlds.lore.is_known(W, &"by_survey")).is_true()
	var entry: LoreStates.Found = _game.worlds.lore.get_found(W, &"by_survey")
	assert_that(entry.source).is_equal(LoreRules.TEAM_SOURCE)


func test_a_drone_photo_reveals_the_drone_entry() -> void:
	DroneFlightEffects.photograph(_game, W, [])
	assert_array(_game.worlds.lore.known_ids(W)).contains_exactly([&"by_drone"])


func test_the_record_shows_only_known_lore_in_the_lore_notes() -> void:
	assert_int(RecordLore.rows(_game, W).size()).is_equal(0)
	LoreRules.reveal_role(_game, W, StartingStaff.ANALYST)
	var rows: Array[RecordText.Row] = RecordLore.rows(_game, W)
	assert_int(rows.size()).is_equal(1)
	assert_str(rows[0].value).starts_with("The slab's carvings")
	assert_str(rows[0].note).contains("team")
	var lore: RecordText.Section = null
	for section: RecordText.Section in RecordFolderText.notes(_game, W):
		if section.title == "Lore":
			lore = section
	assert_object(lore).is_not_null()
	assert_int(lore.rows.size()).is_equal(1)


func test_lore_pays_as_a_historical_discovery_and_only_once() -> void:
	LoreRules.reveal_role(_game, W, StartingStaff.ANALYST)
	var lines: Array[ReportRules.Line] = ReportRules.due(_game, W)
	var lore: Array[ReportRules.Line] = lines.filter(
		func(l: ReportRules.Line) -> bool: return l.finding.id == "lore:by_analyst"
	)
	assert_int(lore.size()).is_equal(1)
	assert_that(lore[0].finding.price_key).is_equal(&"historical")
	assert_int(lore[0].rate).is_equal(_game.balance.report_first_percent)
	var price: int = _game.balance.report_prices_k[&"historical"]
	assert_int(lore[0].amount_k).is_equal(price * _game.balance.report_first_percent / 100)
	var command := ReportWorldCommand.create(W)
	command.apply(_game)
	var again: Array[ReportRules.Line] = ReportRules.due(_game, W)
	(
		assert_int(
			(
				again
				. filter(
					func(l: ReportRules.Line) -> bool: return l.finding.id.begins_with("lore:")
				)
				. size()
			)
		)
		. is_equal(0)
	)


func test_lore_saves_and_an_older_save_without_it_loads() -> void:
	LoreRules.reveal_role(_game, W, StartingStaff.ANALYST)
	var data: Dictionary = _game.worlds.to_dict()
	assert_array(WorldsState.validate_dict(data)).is_empty()
	var loaded: WorldsState = WorldsState.from_dict(data)
	assert_bool(loaded.lore.is_known(W, &"by_analyst")).is_true()
	data.erase("lore")
	assert_array(WorldsState.validate_dict(data)).is_empty()
	assert_array(WorldsState.from_dict(data).lore.known_ids(W)).is_empty()
	data["lore"] = {W: {"x": {"source": 3}}}
	assert_array(WorldsState.validate_dict(data)).is_not_empty()


func test_a_lore_entry_needs_an_id_text_and_a_finder() -> void:
	var def := WorldDef.new()
	def.lore = [_entry(&"", &"K", [true]), _entry(&"a", &"K", [])]
	assert_int(def.get_content_errors({}).size()).is_equal(2)
	def.lore = [_entry(&"a", &"K", [true]), _entry(&"a", &"K", [true])]
	assert_int(def.get_content_errors({}).size()).is_equal(1)


func _defs() -> Dictionary[String, WorldDef]:
	var defs: Dictionary[String, WorldDef] = {}
	for file: String in DirAccess.get_files_at(WORLDS_DIR):
		if file.ends_with(".tres"):
			defs[file.get_basename()] = load("%s/%s" % [WORLDS_DIR, file]) as WorldDef
	return defs


func _texts() -> Dictionary:
	var texts: Dictionary = {}
	var file := FileAccess.open("res://localization/gate.csv", FileAccess.READ)
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3:
			texts[row[0]] = [row[1], row[2]]
	return texts


func test_authored_lore_has_finders_text_in_both_languages_and_names_no_other_location() -> void:
	var defs: Dictionary[String, WorldDef] = _defs()
	var texts: Dictionary = _texts()
	var with_lore: int = 0
	for code: String in defs:
		for entry: WorldLoreDef in defs[code].lore:
			with_lore += 1
			assert_bool(entry.has_finder()).is_true()
			assert_bool(texts.has(String(entry.text_key))).is_true()
			for language: int in 2:
				var text: String = texts[String(entry.text_key)][language]
				assert_bool(text.length() > 20 and not text.begins_with("[")).is_true()
				for other: String in defs:
					if other == code:
						continue
					var pattern := RegEx.create_from_string("(?i)\\b%s\\b" % other)
					(
						assert_bool(pattern.search(text) == null)
						. override_failure_message("%s lore names %s" % [code, other])
						. is_true()
					)
	assert_int(with_lore).is_equal(31)
	assert_bool(defs["crown"].lore[0].by_drone and defs["threshold"].lore[0].by_drone).is_true()
	assert_array(defs["sill"].lore[0].roles).contains_exactly([StartingStaff.ANALYST])
