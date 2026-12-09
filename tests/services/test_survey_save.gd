## Tests for save step v38 -> v39 (M12-02): "military" teams become "survey", the blind flag
## goes, and O11 Survival training leaves the research lists, the benches and the flags; the
## input is untouched and a second run changes nothing. A migrated save loads.
## Bible: technical-architecture.md#save-system
extends GdUnitTestSuite


func _v38() -> Dictionary:
	return {
		"format_version": 38,
		"state":
		{
			"expeditions":
			{
				"teams":
				[{"mode": "away", "purpose": "military", "blind": true}, {"purpose": "salvage"}]
			},
			"research":
			{
				"done": ["expedition_training", "survival_training"],
				"revealed": ["survival_training"],
				"opened": [],
				"benches":
				{
					"room_a": {"active": "survival_training", "ticks_done": 12, "queue": []},
					"room_b": {"active": "", "ticks_done": 0, "queue": ["survival_training", "x"]},
				},
			},
			"flags": {"survival_training": true, "other": true},
		},
	}


func test_step_renames_military_and_retires_the_blind_rule_and_o11() -> void:
	var data: Dictionary = _v38()
	var migrated: Dictionary = SaveStepV39.migrate(data)
	var state: Dictionary = migrated["state"]
	var teams: Array = state["expeditions"]["teams"]
	assert_str(teams[0]["purpose"]).is_equal("survey")
	var first: Dictionary = teams[0]
	assert_bool(first.has("blind")).is_false()
	assert_str(teams[1]["purpose"]).is_equal("salvage")
	var research: Dictionary = state["research"]
	assert_array(research["done"]).is_equal(["expedition_training"])
	assert_array(research["revealed"]).is_empty()
	assert_str(research["benches"]["room_a"]["active"]).is_empty()
	assert_int(research["benches"]["room_a"]["ticks_done"]).is_equal(0)
	assert_array(research["benches"]["room_b"]["queue"]).is_equal(["x"])
	assert_dict(state["flags"]).is_equal({"other": true})
	assert_str(data["state"]["expeditions"]["teams"][0]["purpose"]).is_equal("military")
	assert_dict(SaveStepV39.migrate(migrated)).is_equal(migrated)


func test_old_log_lines_read_military_as_survey() -> void:
	assert_int(PurposeRules.from_name("military")).is_equal(ExpeditionState.Purpose.SURVEY)
	assert_str(PurposeRules.name_of(ExpeditionState.Purpose.SURVEY)).is_equal("survey")


func test_a_saved_game_round_trips_from_v38() -> void:
	var game: GameState = ClassicStart.new_game(7)
	var data: Dictionary = {"format_version": 38, "state": game.to_dict()}
	var migrated: Result = SaveMigrator.migrate(data)
	assert_bool(migrated.is_ok).is_true()
	var result: Dictionary = migrated.value
	assert_int(result["format_version"]).is_equal(SaveMigrator.TARGET_VERSION)
	var state: Dictionary = result["state"]
	assert_array(GameState.validate_dict(state)).is_empty()
