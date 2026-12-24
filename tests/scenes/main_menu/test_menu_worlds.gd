## Which world stands behind the main menu: only visited ones, another each time, and the words
## about the save.
## Bible: docs/bible/art-and-audio.md#ui-and-typography
extends GdUnitTestSuite


func _state() -> GameState:
	var state := ClassicStart.new_game(5, Registry.balance())
	state.worlds.statuses[&"world_b"] = WorldsState.WorldStatus.SURVEYED
	state.worlds.statuses[&"world_a"] = WorldsState.WorldStatus.VISITED
	state.worlds.statuses[&"world_seen"] = WorldsState.WorldStatus.PROBED
	state.worlds.statuses[&"world_dialed"] = WorldsState.WorldStatus.LOCKED
	return state


func _returned(world_id: StringName, tick: int) -> LogEntry:
	var entry := LogEntry.new()
	entry.kind = &"expedition"
	entry.world_id = world_id
	entry.tick = tick
	entry.args = {"reason": "returned"}
	return entry


func test_only_worlds_a_team_came_home_from() -> void:
	assert_array(MenuWorlds.visited(_state())).is_equal([&"world_a", &"world_b"])


func test_pick_differs_from_the_last_when_it_can() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var worlds: Array[StringName] = [&"a", &"b", &"c"]
	for _try: int in 30:
		assert_str(String(MenuWorlds.pick(worlds, &"b", rng))).is_not_equal("b")
	var one: Array[StringName] = [&"b"]
	assert_str(String(MenuWorlds.pick(one, &"b", rng))).is_equal("b")
	var none: Array[StringName] = []
	assert_str(String(MenuWorlds.pick(none, &"", rng))).is_empty()


func test_visited_day_is_the_last_return() -> void:
	var state: GameState = _state()
	state.operations_log.entries.append(_returned(&"world_a", 10))
	state.operations_log.entries.append(_returned(&"world_a", TimeMath.TICKS_PER_DAY * 4 + 5))
	state.operations_log.entries.append(_returned(&"world_b", TimeMath.TICKS_PER_DAY * 9))
	assert_int(MenuWorlds.visited_day(state, &"world_a")).is_equal(5)
	assert_int(MenuWorlds.visited_day(state, &"world_seen")).is_equal(0)


func test_save_line_has_every_number() -> void:
	var line: String = MenuWorlds.save_line(_state())
	assert_str(line).not_contains("{")
	assert_str(line).contains("2")
