## Tests for the location record's names and status (M11-02): RenameWorldCommand trims, checks
## length and characters and resets on an empty name; WorldsState.names saves and validates;
## the record status maps from WorldStatus; save step v33 -> v34 adds the names; the record's
## confidence names are translated.
## Bible: docs/content/location-record.md sections 1, 2 and 5
extends GdUnitTestSuite

const DialFixture := preload("res://tests/gate/dial_fixture.gd")
const S := WorldsState.WorldStatus
const R := WorldsState.RecordStatus


func _known_state() -> GameState:
	var game: GameState = DialFixture.state()
	WorldProgress.raise_status(game, DialFixture.OPEN_ID, S.LOCKED)
	game.events.drain()
	return game


## A rename stores the trimmed name and posts world_renamed; an empty name resets it.
func test_rename_trims_and_resets() -> void:
	var game := _known_state()
	var command := RenameWorldCommand.create(DialFixture.OPEN_ID, "  Frost Gate  ")
	assert_bool(command.validate(game).is_ok).is_true()
	command.apply(game)
	assert_str(game.worlds.name_of(DialFixture.OPEN_ID)).is_equal("Frost Gate")
	var events: Array[SimEvent] = game.events.drain()
	assert_int(events.size()).is_equal(1)
	assert_str(events[0].name).is_equal(&"world_renamed")
	assert_array(events[0].args).is_equal([DialFixture.OPEN_ID])
	var reset := RenameWorldCommand.create(DialFixture.OPEN_ID, "   ")
	assert_bool(reset.validate(game).is_ok).is_true()
	reset.apply(game)
	assert_str(game.worlds.name_of(DialFixture.OPEN_ID)).is_empty()
	assert_bool(game.worlds.names.has(DialFixture.OPEN_ID)).is_false()


## Names over 32 characters (after trimming), control characters and line breaks are refused;
## exactly 32 is fine. Unknown worlds and worlds not yet reached are refused.
func test_rename_rejects_bad_input() -> void:
	var game := _known_state()
	var bad: Array[String] = ["a".repeat(33), "Frost\nGate", "Frost\tGate", "Ga\u0007te", "x\u0085"]
	for text: String in bad:
		var result := RenameWorldCommand.create(DialFixture.OPEN_ID, text).validate(game)
		assert_str(result.error_code).override_failure_message(text).is_equal(&"invalid_name")
	var longest := RenameWorldCommand.create(DialFixture.OPEN_ID, " %s " % "b".repeat(32))
	assert_bool(longest.validate(game).is_ok).is_true()
	var nowhere := RenameWorldCommand.create(&"nowhere", "X").validate(game)
	assert_str(nowhere.error_code).is_equal(&"unknown_world")
	var unreached := RenameWorldCommand.create(DialFixture.BURIED_ID, "X").validate(game)
	assert_str(unreached.error_code).is_equal(&"unknown_world")


## The command rebuilds from its dict; malformed data fails.
func test_rename_round_trip() -> void:
	var command := RenameWorldCommand.create(&"world_0001", "Frost Gate")
	var result: Result = CommandFactory.from_dict(command.to_dict())
	assert_bool(result.is_ok).is_true()
	var rebuilt: RenameWorldCommand = result.value
	assert_str(rebuilt.world_id).is_equal(&"world_0001")
	assert_str(rebuilt.new_name).is_equal("Frost Gate")
	var malformed := RenameWorldCommand.from_dict({"world_id": "w", "name": 3})
	assert_str(malformed.error_code).is_equal(&"malformed_command")


## Names survive a JSON round trip; bad saved names are reported.
func test_names_save_and_validate() -> void:
	var worlds := WorldsState.new()
	worlds.names[&"abydos"] = "Frost Gate"
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(worlds.to_dict()))
	assert_array(WorldsState.validate_dict(parsed)).is_empty()
	assert_str(WorldsState.from_dict(parsed).name_of(&"abydos")).is_equal("Frost Gate")
	var cases: Array = [[], {"": "X"}, {"a": ""}, {"a": 3}, {"a": " X"}, {"a": "x".repeat(33)}]
	for names: Variant in cases:
		var data: Dictionary = parsed.duplicate(true)
		data["names"] = names
		(
			assert_array(WorldsState.validate_dict(data))
			. override_failure_message(str(names))
			. is_not_empty()
		)
	parsed.erase("names")
	assert_array(WorldsState.validate_dict(parsed)).contains(["missing 'names'"])


## The record status is a pure mapping from the world status.
func test_record_status_mapping() -> void:
	var expected: Dictionary[S, R] = {
		S.UNKNOWN: R.PRELIMINARY,
		S.LOCKED: R.PRELIMINARY,
		S.PROBED: R.IMAGED,
		S.SURVEYED: R.SURVEYED,
		S.CONTACTED: R.SURVEYED,
	}
	for status: S in expected:
		assert_int(WorldsState.record_status_for(status)).is_equal(expected[status])
	assert_int(WorldsState.RECORD_STATUS_KEYS.size()).is_equal(R.size())


## A v33 save gains empty names, keeps its report confidences and loads as valid state.
func test_v33_save_migrates() -> void:
	var game := _known_state()
	WorldProgress.raise_fact(
		game,
		WorldProgress.FactChange.create(
			DialFixture.OPEN_ID, WorldReport.Fact.THREAT, WorldReport.Confidence.FAIR, &"moth"
		)
	)
	var state: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	var worlds: Dictionary = state["worlds"]
	worlds.erase("names")
	var save := {"format_version": 33, "tick": 0, "state": state}
	var result: Result = SaveMigrator.migrate(save)
	assert_bool(result.is_ok).is_true()
	var migrated: Dictionary = result.value
	var version: int = migrated["format_version"]
	assert_int(version).is_equal(SaveMigrator.TARGET_VERSION)
	var migrated_state: Dictionary = migrated["state"]
	assert_array(GameState.validate_dict(migrated_state)).is_empty()
	var loaded: GameState = GameState.from_dict(migrated_state)
	assert_dict(loaded.worlds.names).is_empty()
	var report: WorldReport = loaded.worlds.report_of(DialFixture.OPEN_ID)
	assert_int(report.confidence_of(WorldReport.Fact.THREAT)).is_equal(WorldReport.Confidence.FAIR)
	assert_bool(worlds.has("names")).is_false()


## The step leaves a save without a worlds section alone.
func test_v34_step_without_worlds() -> void:
	var data := {"format_version": 33, "state": {}}
	assert_dict(SaveStepV34.migrate(data)).is_equal(data)


## The record's names of the confidences and statuses, and the default name, exist in English
## and Brazilian Portuguese.
func test_record_strings_translate() -> void:
	var keys: Array[StringName] = []
	keys.append_array(WorldReport.CONFIDENCE_KEYS)
	keys.append_array(WorldsState.RECORD_STATUS_KEYS)
	keys.append(WorldNames.DEFAULT_KEY)
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for key: StringName in keys:
			assert_str(tr(key)).override_failure_message(key).is_not_equal(String(key))
	TranslationServer.set_locale("en")
	assert_str(tr(WorldReport.CONFIDENCE_KEYS[WorldReport.Confidence.POOR])).is_equal("Estimated")
	assert_str(tr(WorldNames.DEFAULT_KEY)).is_equal("Unnamed location")
