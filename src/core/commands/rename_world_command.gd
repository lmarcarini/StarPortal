class_name RenameWorldCommand
extends Command
## The player names a world's location record, replacing the old name; the name is trimmed, and
## an empty one resets the world to "Unnamed location" (WorldNames.DEFAULT_KEY). Posts
## world_renamed(world id) when applied.
## Bible: docs/content/location-record.md section 1 (first dial) and section 5 (Overview),
## technical-architecture.md#simulation-clock-and-commands

## The command's stable type id.
const TYPE: StringName = &"rename_world"

## The world; in the galaxy and known (status above UNKNOWN).
var world_id: StringName = &""
## The new name as typed; trimmed when applied. At most WorldNames.MAX_LENGTH characters after
## trimming, no control characters.
var new_name: String = ""


## Returns a command naming [param world] [param text].
static func create(world: StringName, text: String) -> RenameWorldCommand:
	var command := RenameWorldCommand.new()
	command.world_id = world
	command.new_name = text
	return command


## Rebuilds a command from its to_dict() [param data]. Fails with &"malformed_command" when
## "world_id" or "name" is not a string.
static func from_dict(data: Dictionary) -> Result:
	var world: Variant = data.get("world_id")
	var text: Variant = data.get("name")
	if not world is String or not text is String:
		return Result.fail(&"malformed_command", "%s needs string world_id and name" % TYPE)
	return Result.ok(create(StringName(str(world)), str(text)))


## Returns &"rename_world".
func get_type() -> StringName:
	return TYPE


## Rejects a world not in the galaxy or not yet known (&"unknown_world") and a name that is
## too long or holds a control character or line break (&"invalid_name").
func validate(state: GameState) -> CommandResult:
	if state.galaxy == null or state.galaxy.get_world(world_id) == null:
		return CommandResult.fail(&"unknown_world", String(world_id))
	if state.worlds.status_of(world_id) == WorldsState.WorldStatus.UNKNOWN:
		return CommandResult.fail(&"unknown_world", String(world_id))
	var errors: Array[String] = WorldNames.name_errors(new_name)
	if not errors.is_empty():
		return CommandResult.fail(&"invalid_name", "; ".join(errors))
	return CommandResult.ok()


## Saves the trimmed name (an empty one removes the name) and posts world_renamed.
func apply(state: GameState) -> void:
	var trimmed: String = WorldNames.normalised(new_name)
	if trimmed.is_empty():
		state.worlds.names.erase(world_id)
	else:
		state.worlds.names[world_id] = trimmed
	state.events.post(&"world_renamed", [world_id])


## Returns JSON-safe data: type, world id and name.
func to_dict() -> Dictionary:
	return {"type": String(TYPE), "world_id": String(world_id), "name": new_name}
