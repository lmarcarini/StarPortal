class_name WorldNames
extends RefCounted
## The rules of the names the player gives worlds (WorldsState.names, RenameWorldCommand): a
## name is trimmed, at most MAX_LENGTH characters, with no control characters (line breaks
## included). A world with no name shows DEFAULT_KEY, "Unnamed location". Pure static.
## Bible: docs/content/location-record.md section 1 (first dial) and section 5 (Overview)

## Most characters in a name.
const MAX_LENGTH: int = 32
## Translation key of the name a world shows until the player names it.
const DEFAULT_KEY: StringName = &"RECORD_UNNAMED_LOCATION"


## Returns [param text] as it would be saved: without leading or trailing whitespace.
static func normalised(text: String) -> String:
	return text.strip_edges()


## True while [param world_id] waits for the player's name: a known world, not home, unnamed.
static func needs_name(state: GameState, world_id: StringName) -> bool:
	if state.galaxy == null or state.galaxy.get_world(world_id) == null:
		return false
	if state.galaxy.home() != null and state.galaxy.home().id == world_id:
		return false
	if state.worlds.status_of(world_id) == WorldsState.WorldStatus.UNKNOWN:
		return false
	return state.worlds.name_of(world_id).is_empty()


## Returns errors for [param text] as a name, after trimming: longer than MAX_LENGTH, or holding
## a control character (C0, DEL or C1, line breaks included). An empty name is valid: it resets
## the world to DEFAULT_KEY.
static func name_errors(text: String) -> Array[String]:
	var trimmed: String = normalised(text)
	var errors: Array[String] = []
	if trimmed.length() > MAX_LENGTH:
		errors.append("is %d characters, over %d" % [trimmed.length(), MAX_LENGTH])
	for index: int in trimmed.length():
		var code: int = trimmed.unicode_at(index)
		if code < 0x20 or (code >= 0x7f and code <= 0x9f):
			errors.append("has a control character at %d" % index)
			break
	return errors


## Returns errors for saved [param data]: an object mapping non-empty world ids to non-empty,
## already trimmed, valid names.
static func validate_dict(data: Variant) -> Array[String]:
	if not data is Dictionary:
		return ["'names' is not an object"]
	var errors: Array[String] = []
	var name_dict: Dictionary = data
	for world_id: Variant in name_dict:
		var value: Variant = name_dict[world_id]
		if str(world_id).is_empty():
			errors.append("'names' has an empty world id")
		elif not value is String or str(value).is_empty():
			errors.append("name of '%s' is not a non-empty string" % world_id)
		elif normalised(str(value)) != str(value):
			errors.append("name of '%s' is not trimmed" % world_id)
		else:
			for error: String in name_errors(str(value)):
				errors.append("name of '%s' %s" % [world_id, error])
	return errors


## Returns JSON-safe data for [param names].
static func to_dict(names: Dictionary[StringName, String]) -> Dictionary:
	var data: Dictionary = {}
	for world_id: StringName in names:
		data[String(world_id)] = names[world_id]
	return data


## Returns the non-empty string names in [param value] when it is a Dictionary; others are
## dropped.
static func from_dict(value: Variant) -> Dictionary[StringName, String]:
	var names: Dictionary[StringName, String] = {}
	if not value is Dictionary:
		return names
	var name_dict: Dictionary = value
	for world_id: Variant in name_dict:
		var entry: Variant = name_dict[world_id]
		if entry is String and not str(entry).is_empty():
			names[StringName(str(world_id))] = str(entry)
	return names
