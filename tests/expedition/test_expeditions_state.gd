## Tests for the list of teams (ExpeditionsState, ExpeditionsSaveChecks, SaveStepV33): team
## slots, the focus team, team numbers, documents and the order kept base-wide, save checks
## across teams, and the v32 -> v33 step.
## Bible: docs/content/m10-many-teams.md section 5
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const OTHER_WORLD: StringName = &"world_other"


func _json(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data))


## A game with a Salvage team (T-1) out on Fixture.WORLD_ID.
func _game_with_team() -> GameState:
	var game: GameState = Fixture.state()
	Fixture.set_trip(game, ExpeditionState.Purpose.SALVAGE, Fixture.WORLD_ID, Fixture.ANCHOR_ID)
	return game


## A second team on OTHER_WORLD made of people not on the first team.
func _second_team(game: GameState) -> ExpeditionState:
	var taken: Array = game.expeditions.away_ids()
	var leader: PersonState = Fixture.person_of(game, StartingStaff.SOLDIER, taken)
	var plan: ExpeditionState = game.expeditions.free_slot()
	var purpose: ExpeditionState.Purpose = ExpeditionState.Purpose.MILITARY
	plan.depart(TeamPick.create(leader.id), OTHER_WORLD, purpose, game.clock.tick)
	plan.number = game.expeditions.take_number()
	return plan


func test_new_state_has_no_team_and_a_free_focus() -> void:
	var expeditions := ExpeditionsState.new()
	assert_bool(expeditions.any_out()).is_false()
	assert_array(expeditions.teams()).is_empty()
	assert_int(expeditions.focus(&"").mode).is_equal(ExpeditionState.Mode.IDLE)
	assert_object(expeditions.focus(&"")).is_same(expeditions.free_slot())
	assert_array(ExpeditionsState.validate_dict(_json(expeditions.to_dict()))).is_empty()


func test_numbers_count_up_and_survive_a_return() -> void:
	var game: GameState = _game_with_team()
	assert_int(game.expedition.number).is_equal(1)
	game.expedition.clear()
	assert_bool(game.expeditions.any_out()).is_false()
	Fixture.set_trip(game, ExpeditionState.Purpose.SCIENTIFIC, Fixture.WORLD_ID)
	assert_int(game.expedition.number).is_equal(2)
	assert_int(game.expeditions.next_number).is_equal(3)


func test_focus_is_the_team_on_the_ring_world() -> void:
	var game: GameState = _game_with_team()
	var second: ExpeditionState = _second_team(game)
	assert_array(game.expeditions.teams()).has_size(2)
	assert_object(game.expeditions.at_world(OTHER_WORLD)).is_same(second)
	assert_bool(game.expeditions.is_out_at(Fixture.WORLD_ID)).is_true()
	assert_object(game.expeditions.focus(OTHER_WORLD)).is_same(second)
	assert_int(game.expeditions.focus(&"").number).is_equal(1)
	assert_array(game.expeditions.away_ids()).has_size(
		game.expeditions.teams()[0].member_ids().size() + 1
	)


func test_send_team_numbers_the_team() -> void:
	var game: GameState = Fixture.state()
	var simulation: Simulation = Fixture.simulation(game)
	ProbeFixture.open(simulation)
	var sent: CommandResult = simulation.submit(Fixture.survey(game))
	assert_bool(sent.is_ok).override_failure_message(str(sent.error_code)).is_true()
	assert_bool(game.expedition.is_out()).is_true()
	assert_int(game.expedition.number).is_equal(1)
	assert_int(game.expeditions.next_number).is_equal(2)


func test_two_teams_round_trip_with_documents_and_order() -> void:
	var game: GameState = _game_with_team()
	_second_team(game)
	game.expeditions.add_document("object", Fixture.WORLD_ID, Fixture.ANCHOR_ID, 0)
	var data: Dictionary = _json(game.to_dict())
	assert_array(GameState.validate_dict(data)).is_empty()
	var loaded: GameState = GameState.from_dict(data)
	assert_array(loaded.expeditions.teams()).has_size(2)
	assert_int(loaded.expeditions.at_world(OTHER_WORLD).number).is_equal(2)
	assert_array(loaded.expeditions.documents).has_size(1)
	assert_dict(_json(loaded.expeditions.to_dict())).is_equal(_json(game.expeditions.to_dict()))


func test_a_returned_team_is_not_saved() -> void:
	var game: GameState = _game_with_team()
	game.expedition.clear()
	var data: Dictionary = _json(game.expeditions.to_dict())
	var teams: Array = data["teams"]
	assert_array(teams).is_empty()
	var next: float = data["next_number"]
	assert_float(next).is_equal(2.0)


func test_bad_team_lists_refused() -> void:
	var game: GameState = _game_with_team()
	_second_team(game)
	var base: Dictionary = _json(game.expeditions.to_dict())
	var cases: Array[Dictionary] = []
	var data: Dictionary = base.duplicate(true)
	data["teams"][1]["world_id"] = String(Fixture.WORLD_ID)
	cases.append(data)
	data = base.duplicate(true)
	data["teams"][1]["leader_id"] = data["teams"][0]["leader_id"]
	cases.append(data)
	data = base.duplicate(true)
	data["teams"][1]["number"] = 1
	cases.append(data)
	data = base.duplicate(true)
	data["teams"][1]["number"] = 9
	cases.append(data)
	data = base.duplicate(true)
	data["teams"][0] = _json(ExpeditionState.new().to_dict())
	cases.append(data)
	data = base.duplicate(true)
	data["next_number"] = 0
	cases.append(data)
	data = base.duplicate(true)
	data["documents"] = [{"kind": "nope"}]
	cases.append(data)
	data = base.duplicate(true)
	data["teams"] = {}
	cases.append(data)
	for index: int in cases.size():
		assert_array(ExpeditionsState.validate_dict(cases[index])).is_not_empty()


func test_v32_away_expedition_becomes_team_one() -> void:
	var game: GameState = _game_with_team()
	var old: Dictionary = _json(game.expedition.to_dict())
	old.erase("number")
	old["documents"] = [{"world_id": "w", "kind": "object", "target_id": "t", "tick": 0}]
	old["order"] = game.expeditions.order.to_dict()
	var state: Dictionary = _json(game.to_dict())
	state.erase("expeditions")
	state["expedition"] = old
	var save := {"format_version": 32, "tick": 0, "state": state}
	var result: Result = SaveMigrator.migrate(save)
	assert_bool(result.is_ok).is_true()
	var migrated: Dictionary = result.value
	var version: int = migrated["format_version"]
	assert_int(version).is_equal(SaveMigrator.TARGET_VERSION)
	var migrated_state: Dictionary = migrated["state"]
	assert_bool(migrated_state.has("expedition")).is_false()
	assert_array(GameState.validate_dict(migrated_state)).is_empty()
	var loaded: GameState = GameState.from_dict(migrated_state)
	assert_int(loaded.expedition.number).is_equal(1)
	assert_int(loaded.expeditions.next_number).is_equal(2)
	assert_array(loaded.expeditions.documents).has_size(1)
	assert_dict(save["state"]).contains_keys(["expedition"])


func test_v32_idle_expedition_becomes_no_team() -> void:
	var old: Dictionary = _json(ExpeditionState.new().to_dict())
	old["documents"] = []
	old["order"] = MissionOrder.new().to_dict()
	var section: Dictionary = SaveStepV33.expeditions_from(old)
	assert_array(section["teams"]).is_empty()
	assert_int(section["next_number"]).is_equal(1)
	assert_array(ExpeditionsState.validate_dict(_json(section))).is_empty()
