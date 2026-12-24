class_name MenuWorlds
extends RefCounted
## Which world stands behind the main menu, and the words about a save: only worlds a team of
## that save came home from, so the menu never shows a place the player has not been, and
## another one than last time when there is a choice. Pure static.
## Bible: docs/bible/art-and-audio.md#ui-and-typography


## The worlds of [param state] a team came home from, sorted by id; home is never one.
static func visited(state: GameState) -> Array[StringName]:
	var found: Array[StringName] = []
	for world_id: StringName in state.worlds.statuses:
		if not state.worlds.has_reached(world_id, WorldsState.WorldStatus.VISITED):
			continue
		if _is_home(state, world_id):
			continue
		found.append(world_id)
	found.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return found


## One of [param worlds] drawn from [param rng], not [param last] when there is another; &""
## with none.
static func pick(
	worlds: Array[StringName], last: StringName, rng: RandomNumberGenerator
) -> StringName:
	if worlds.is_empty():
		return &""
	var choice: Array[StringName] = worlds.duplicate()
	if choice.size() > 1:
		choice.erase(last)
	return choice[rng.randi_range(0, choice.size() - 1)]


## The day (from 1) a team last came home from [param world_id], or 0 when the log of
## [param state] no longer says.
static func visited_day(state: GameState, world_id: StringName) -> int:
	for index: int in range(state.operations_log.entries.size() - 1, -1, -1):
		var entry: LogEntry = state.operations_log.entries[index]
		if entry.world_id == world_id and DebriefRules.is_return_entry(entry):
			return TimeMath.day_index(entry.tick) + 1
	return 0


## The line under Continue: the day, the staff and the worlds visited of [param state].
static func save_line(state: GameState) -> String:
	return (
		_tr(&"MENU_SAVE_LINE")
		. format(
			{
				"day": TimeMath.day_index(state.clock.tick) + 1,
				"staff": state.staff.people.size(),
				"worlds": visited(state).size(),
			}
		)
	)


static func _is_home(state: GameState, world_id: StringName) -> bool:
	if state.galaxy == null:
		return false
	return state.galaxy.home() != null and state.galaxy.home().id == world_id


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
