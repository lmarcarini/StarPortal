## Tests for M13-01's save v36: the developed kits (ResearchState.kits) and a team's loadout
## (ExpeditionState.loadout) round trip and validate; SaveStepV36 gives a v35 save no kits and
## empty loadouts.
## Bible: technical-architecture.md#save-system; docs/content/act1-locations.md section 3
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")


func _json(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data))


func _game_with_team() -> GameState:
	var game: GameState = Fixture.state()
	Fixture.set_trip(game, ExpeditionState.Purpose.SALVAGE, Fixture.WORLD_ID, Fixture.ANCHOR_ID)
	game.research.kits.append(ConditionRules.DESERT_GEAR)
	game.expedition.loadout.append(ConditionRules.CLIMBING_RIG)
	return game


func test_kits_and_loadout_round_trip() -> void:
	var game: GameState = _game_with_team()
	var state: Dictionary = _json(game.to_dict())
	assert_array(GameState.validate_dict(state)).is_empty()
	var loaded: GameState = GameState.from_dict(state)
	assert_array(loaded.research.kits).is_equal([ConditionRules.DESERT_GEAR])
	assert_array(loaded.expedition.loadout).is_equal([ConditionRules.CLIMBING_RIG])


func test_bad_kits_and_loadouts_are_refused() -> void:
	var research: Dictionary = _json(ResearchState.new().to_dict())
	assert_array(ResearchState.validate_dict(research)).is_empty()
	for bad: Variant in [null, "kit", [""], ["a", "a"], [3]]:
		var copy: Dictionary = research.duplicate(true)
		copy["kits"] = bad
		assert_array(ResearchState.validate_dict(copy)).is_not_empty()
	research.erase("kits")
	assert_array(ResearchState.validate_dict(research)).is_not_empty()
	var team: Dictionary = _json(_game_with_team().expedition.to_dict())
	assert_array(ExpeditionState.validate_dict(team)).is_empty()
	for bad: Variant in [null, [""], ["a", "a"], ["a", "b", "c", "d"]]:
		var copy: Dictionary = team.duplicate(true)
		copy["loadout"] = bad
		assert_array(ExpeditionState.validate_dict(copy)).is_not_empty()
	var idle: Dictionary = _json(ExpeditionState.new().to_dict())
	assert_array(ExpeditionState.validate_dict(idle)).is_empty()
	idle["loadout"] = ["kit_rebreathers"]
	assert_array(ExpeditionState.validate_dict(idle)).is_not_empty()


func test_clear_drops_the_loadout() -> void:
	var game: GameState = _game_with_team()
	game.expedition.clear()
	assert_array(game.expedition.loadout).is_empty()


## A v35 save (no kits, teams without loadouts) migrates to valid state with none of either;
## the input is not changed.
func test_v35_save_migrates() -> void:
	var game: GameState = _game_with_team()
	game.research.kits.clear()
	game.expedition.loadout.clear()
	var state: Dictionary = _json(game.to_dict())
	var research: Dictionary = state["research"]
	research.erase("kits")
	var expeditions: Dictionary = state["expeditions"]
	var teams: Array = expeditions["teams"]
	assert_array(teams).is_not_empty()
	for team: Dictionary in teams:
		team.erase("loadout")
	var save := {"format_version": 35, "tick": 0, "state": state}
	var result: Result = SaveMigrator.migrate(save)
	assert_bool(result.is_ok).is_true()
	var migrated: Dictionary = result.value
	assert_int(SaveFields.read_int(migrated["format_version"])).is_equal(
		SaveMigrator.TARGET_VERSION
	)
	var migrated_state: Dictionary = migrated["state"]
	assert_array(GameState.validate_dict(migrated_state)).is_empty()
	var loaded: GameState = GameState.from_dict(migrated_state)
	assert_array(loaded.research.kits).is_empty()
	assert_array(loaded.expedition.loadout).is_empty()
	assert_bool(research.has("kits")).is_false()


func test_v36_step_without_state() -> void:
	var data := {"format_version": 35}
	assert_dict(SaveStepV36.migrate(data)).is_equal(data)
	var no_teams := {"format_version": 35, "state": {"expeditions": {"teams": "x"}}}
	assert_dict(SaveStepV36.migrate(no_teams)).is_equal(no_teams)
