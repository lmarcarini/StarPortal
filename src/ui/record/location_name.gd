class_name LocationName
extends RefCounted
## How the player reads a location's name (owner, 2026-12-20): the name they gave it, else
## "Unnamed location" and its address code. The internal name (a WorldDef's name key or a
## generated designation) is never shown. Home keeps its own name. Pure static.
## Bible: docs/content/m19-factions-and-log.md section 2


## The name of [param world_id]: the player's name, else "Unnamed location K7·3A". Home is
## named by its WorldDef ("CAIRN").
static func of(world_id: StringName, state: GameState) -> String:
	if _is_home(world_id, state):
		return _home_name(world_id)
	var given: String = _given(world_id, state)
	if not given.is_empty():
		return given
	return "%s %s" % [_tr(WorldNames.DEFAULT_KEY), AddressCode.of_world(world_id, state)]


## The name of [param world_id] with its code, for search and places that show both:
## "Verdant (K7·3A)", or "Unnamed location K7·3A".
static func with_code(world_id: StringName, state: GameState) -> String:
	var given: String = _given(world_id, state)
	if given.is_empty() or _is_home(world_id, state):
		return of(world_id, state)
	return "%s (%s)" % [given, AddressCode.of_world(world_id, state)]


## The player's name for [param world_id]; "" when unnamed.
static func given_name(world_id: StringName, state: GameState) -> String:
	return _given(world_id, state)


## [param text] with every "{@world_id}" token replaced by the player's name for that location,
## else its address code, so authored texts (documents, requests, conversations) name a location
## the way the player reads it. Names come from [param state], else from the running simulation.
static func fill(text: String, state: GameState = null) -> String:
	if not text.contains("{@"):
		return text
	if state == null and SimClock.simulation != null:
		state = SimClock.simulation.state
	var regex := RegEx.create_from_string("\\{@([a-z0-9_]+)\\}")
	var out: String = text
	for found: RegExMatch in regex.search_all(text):
		var world_id := StringName(found.get_string(1))
		var shown: String = _given(world_id, state)
		if shown.is_empty():
			shown = AddressCode.of_world(world_id, state)
		out = out.replace(found.get_string(0), shown)
	return out


static func _given(world_id: StringName, state: GameState) -> String:
	if state == null or state.worlds == null:
		return ""
	return state.worlds.name_of(world_id)


static func _is_home(world_id: StringName, state: GameState) -> bool:
	if state == null or state.galaxy == null or state.galaxy.home() == null:
		return false
	return state.galaxy.home().id == world_id


static func _home_name(world_id: StringName) -> String:
	var def: WorldDef = Registry.get_def(world_id) as WorldDef
	if def == null or def.name_key.is_empty():
		return ""
	return _tr(def.name_key)


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
