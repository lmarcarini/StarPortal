## Tests for M12-05's save v35: SaveStepV35 maps each v34 standing to the step the game showed
## (both sides of every band edge), drops the point causes, marks factions a team contacted,
## and a migrated save loads; the saved step is validated; the content thresholds are re-pointed
## (research gates at Friendly and Allied, incursions at Hostile) and the factions carry traits.
## Bible: docs/content/location-record.md section 7; technical-architecture.md#save-system
extends GdUnitTestSuite

const A := FactionRules.Attitude


func test_band_edges_map_both_ways() -> void:
	var cases: Dictionary[int, int] = {
		-100: A.HOSTILE,
		-50: A.HOSTILE,
		-49: A.UNFRIENDLY,
		-10: A.UNFRIENDLY,
		-9: A.NEUTRAL,
		24: A.NEUTRAL,
		25: A.FRIENDLY,
		59: A.FRIENDLY,
		60: A.ALLIED,
		100: A.ALLIED,
	}
	for value: int in cases:
		var step: int = SaveStepV35.step_of(value)
		assert_int(step).override_failure_message(str(value)).is_equal(cases[value])
		var as_json: int = SaveStepV35.step_of(float(value))
		assert_int(as_json).is_equal(cases[value])
	assert_str(str(SaveStepV35.step_of("high"))).is_equal("high")


func _v34_save() -> Dictionary:
	var game := ClassicStart.new_game(3)
	var state: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	var factions: Dictionary = state["factions"]
	factions.erase("alignment")
	factions.erase("contact_gained")
	factions["standing"] = {"faction_kindred": 25, "faction_ossar": -50, "faction_x": -9}
	factions["causes"] = {
		"faction_kindred": [{"tick": 0, "delta": 2, "key": "CAUSE_TEAM_CONTACT"}],
		"faction_ossar": [{"tick": 0, "delta": -5, "key": "STORY_CAUSE"}],
	}
	return {"format_version": 34, "tick": 0, "state": state}


func test_v34_save_migrates_and_loads() -> void:
	var save: Dictionary = _v34_save()
	var result: Result = SaveMigrator.migrate(save)
	assert_bool(result.is_ok).is_true()
	var migrated: Dictionary = result.value
	assert_int(SaveFields.read_int(migrated["format_version"])).is_equal(
		SaveMigrator.TARGET_VERSION
	)
	var state: Dictionary = migrated["state"]
	assert_array(GameState.validate_dict(state)).is_empty()
	var loaded: GameState = GameState.from_dict(state)
	assert_int(FactionRules.attitude(loaded, &"faction_kindred")).is_equal(A.FRIENDLY)
	assert_int(FactionRules.attitude(loaded, &"faction_ossar")).is_equal(A.HOSTILE)
	assert_int(FactionRules.attitude(loaded, &"faction_x")).is_equal(A.NEUTRAL)
	assert_dict(loaded.factions.causes).is_empty()
	assert_array(loaded.factions.contact_gained).is_equal([&"faction_kindred"])
	var old_state: Dictionary = save["state"]
	var old: Dictionary = old_state["factions"]
	assert_bool(old.has("standing")).is_true()


func test_bad_standing_is_rejected_after_migration() -> void:
	var save: Dictionary = _v34_save()
	var old_state: Dictionary = save["state"]
	var old_factions: Dictionary = old_state["factions"]
	var standing: Dictionary = old_factions["standing"]
	standing["faction_kindred"] = "high"
	var migrated: Dictionary = SaveStepV35.migrate(save)
	var migrated_state: Dictionary = migrated["state"]
	var errors: Array[String] = GameState.validate_dict(migrated_state)
	assert_array(errors).is_not_empty()


func test_a_standing_that_is_not_an_object_is_rejected() -> void:
	var save: Dictionary = _v34_save()
	var old_state: Dictionary = save["state"]
	var old_factions: Dictionary = old_state["factions"]
	old_factions["standing"] = [10, -40]
	var migrated: Dictionary = SaveStepV35.migrate(save)
	var migrated_state: Dictionary = migrated["state"]
	assert_array(GameState.validate_dict(migrated_state)).is_not_empty()


func test_step_without_factions_is_left_alone() -> void:
	var data := {"format_version": 34, "state": {}}
	assert_dict(SaveStepV35.migrate(data)).is_equal(data)


func test_saved_step_is_validated() -> void:
	var game := ClassicStart.new_game(3)
	game.factions.alignment[&"faction_kindred"] = A.ALLIED
	var data: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	assert_array(GameState.validate_dict(data)).is_empty()
	var factions: Dictionary = data["factions"]
	var steps: Dictionary = factions["alignment"]
	for bad: Variant in [5, -1, 1.5, "Allied", null]:
		steps["faction_kindred"] = bad
		(
			assert_array(GameState.validate_dict(data))
			. override_failure_message(str(bad))
			. is_not_empty()
		)
	steps["faction_kindred"] = A.ALLIED
	assert_array(GameState.validate_dict(data)).is_empty()
	factions.erase("contact_gained")
	assert_array(GameState.validate_dict(data)).is_not_empty()


func test_research_gates_point_at_steps() -> void:
	var gates: Dictionary[StringName, int] = {
		&"dialects_kindred": A.FRIENDLY,
		&"dialects_ossar": A.FRIENDLY,
		&"cultural_exchange_kindred": A.FRIENDLY,
		&"cultural_exchange_ossar": A.FRIENDLY,
		&"alien_physiology": A.ALLIED,
	}
	for id: StringName in gates:
		var def: ResearchDef = Registry.get_def(id) as ResearchDef
		var gate: StandingAtLeastCondition = def.reveal_when[0]
		assert_int(gate.step).override_failure_message(String(id)).is_equal(gates[id])
	var liaison: ResearchDef = Registry.get_def(&"committee_liaison") as ResearchDef
	var liaison_gate: FirstTripCondition = liaison.reveal_when[0]
	assert_str(String(liaison_gate.line)).is_equal("report")


func test_factions_start_at_steps_with_traits() -> void:
	var kindred: FactionDef = Registry.get_def(&"faction_kindred") as FactionDef
	var ossar: FactionDef = Registry.get_def(&"faction_ossar") as FactionDef
	assert_int(kindred.start_alignment).is_equal(A.NEUTRAL)
	assert_bool(kindred.has_trait(FactionDef.Trait.RECEPTIVE)).is_true()
	assert_int(ossar.start_alignment).is_equal(A.UNFRIENDLY)
	assert_bool(ossar.has_trait(FactionDef.Trait.TERRITORIAL)).is_true()
	assert_array(kindred.get_content_errors({})).is_empty()
	assert_array(ossar.get_content_errors({})).is_empty()


func test_incursions_need_hostile() -> void:
	assert_float(IncursionRules.daily_chance(A.HOSTILE)).is_greater(0.0)
	assert_float(IncursionRules.daily_chance(A.UNFRIENDLY)).is_equal(0.0)
