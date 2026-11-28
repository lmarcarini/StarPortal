## Tests for the saved expedition (ExpeditionState, ExpeditionSaveChecks): an away team round
## trips through JSON and the game state validates; inconsistent data is refused, including a
## team with no leader, more than four people or someone twice (M9-02, save v31; M10-01 moves
## documents to ExpeditionsState and adds the team number).
## Bible: docs/content/m3-beyond-the-ring.md section 9 (saves); m9-expeditions-first.md section 9
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")


func _away() -> ExpeditionState:
	var game: GameState = Fixture.state()
	var expedition: ExpeditionState = game.expedition
	Fixture.set_trip(game, ExpeditionState.Purpose.SALVAGE, Fixture.WORLD_ID, Fixture.ANCHOR_ID)
	expedition.departed_tick = 120
	return expedition


func _json(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data))


func test_new_expedition_is_valid_and_idle() -> void:
	var data: Dictionary = _json(ExpeditionState.new().to_dict())
	assert_array(ExpeditionState.validate_dict(data)).is_empty()
	assert_int(ExpeditionState.from_dict(data).mode).is_equal(ExpeditionState.Mode.IDLE)


func test_away_round_trips() -> void:
	var data: Dictionary = _json(_away().to_dict())
	assert_array(ExpeditionState.validate_dict(data)).is_empty()
	var loaded: ExpeditionState = ExpeditionState.from_dict(data)
	assert_dict(loaded.to_dict()).is_equal(_away().to_dict())
	assert_int(loaded.departed_tick).is_equal(120)


func test_game_state_carries_the_expedition() -> void:
	var game: GameState = Fixture.state()
	Fixture.set_trip(game, ExpeditionState.Purpose.SALVAGE, Fixture.WORLD_ID, Fixture.ANCHOR_ID)
	game.expeditions.add_document("survey_report", Fixture.WORLD_ID, &"", 0)
	var data: Dictionary = _json(game.to_dict())
	assert_array(GameState.validate_dict(data)).is_empty()
	var loaded: GameState = GameState.from_dict(data)
	assert_int(loaded.expedition.mode).is_equal(ExpeditionState.Mode.AWAY)
	assert_int(loaded.expedition.number).is_equal(1)
	assert_array(loaded.expeditions.documents).has_size(1)
	data.erase("expeditions")
	assert_array(GameState.validate_dict(data)).contains(["missing 'expeditions'"])


func test_bad_data_refused() -> void:
	var cases: Array[Dictionary] = []
	var data: Dictionary = _json(_away().to_dict())
	data["mode"] = "lost"
	cases.append(data)
	data = _json(_away().to_dict())
	data["departed_tick"] = -1
	cases.append(data)
	data = _json(_away().to_dict())
	data["day_results"] = ["ok"]
	cases.append(data)
	data = _json(_away().to_dict())
	data["leader_id"] = ""
	cases.append(data)
	data = _json(_away().to_dict())
	var members: Array = data["member_ids"]
	members.append_array(["someone_else", "and_another"])
	cases.append(data)
	data = _json(_away().to_dict())
	data["member_ids"] = [data["leader_id"]]
	cases.append(data)
	data = _json(_away().to_dict())
	data["purpose"] = "scientific"
	cases.append(data)
	data = _json(_away().to_dict())
	data["purpose"] = "survey"
	cases.append(data)
	data = _json(ExpeditionState.new().to_dict())
	data["world_id"] = "x"
	cases.append(data)
	data = _json(_away().to_dict())
	data["number"] = -1
	cases.append(data)
	for index: int in cases.size():
		assert_array(ExpeditionState.validate_dict(cases[index])).is_not_empty()


func test_small_team_and_salvage_search_round_trip() -> void:
	var expedition: ExpeditionState = _away()
	expedition.members.resize(1)
	expedition.target_id = &""
	var data: Dictionary = _json(expedition.to_dict())
	assert_array(ExpeditionState.validate_dict(data)).is_empty()
	var loaded: ExpeditionState = ExpeditionState.from_dict(data)
	assert_array(loaded.member_ids()).has_size(2)
	assert_int(loaded.purpose).is_equal(ExpeditionState.Purpose.SALVAGE)


func _missing() -> ExpeditionState:
	var expedition: ExpeditionState = _away()
	expedition.mode = ExpeditionState.Mode.MISSING
	expedition.day_results.append(ExpeditionState.DAY_MISSED)
	expedition.missed_tick = 120 + Fixture.DAY
	expedition.signal_tick = 120 + Fixture.DAY + 30
	return expedition


func test_missing_team_round_trips() -> void:
	var data: Dictionary = _json(_missing().to_dict())
	assert_array(ExpeditionState.validate_dict(data)).is_empty()
	var loaded: ExpeditionState = ExpeditionState.from_dict(data)
	assert_dict(loaded.to_dict()).is_equal(_missing().to_dict())
	assert_array(loaded.away_ids()).has_size(4)
	var recalled: ExpeditionState = _away()
	recalled.recalled = true
	assert_array(ExpeditionState.validate_dict(_json(recalled.to_dict()))).is_empty()


func test_bad_rescue_data_refused() -> void:
	var cases: Array[Dictionary] = []
	var data: Dictionary = _json(_missing().to_dict())
	data["missed_tick"] = -1
	cases.append(data)
	data = _json(_missing().to_dict())
	data["day_results"] = []
	cases.append(data)
	data = _json(_missing().to_dict())
	data["recalled"] = true
	cases.append(data)
	data = _json(_missing().to_dict())
	data["signal_tick"] = 3
	cases.append(data)
	data = _json(_away().to_dict())
	data["missed_tick"] = 5
	cases.append(data)
	data = _json(_away().to_dict())
	data["day_results"] = ["missed"]
	cases.append(data)
	data = _json(_away().to_dict())
	data["recalled"] = "yes"
	cases.append(data)
	for index: int in cases.size():
		assert_array(ExpeditionState.validate_dict(cases[index])).is_not_empty()
