class_name MusterCommand
extends Command
## Calls a person to the Gate Room for a team (M16-07, docs/content/base-3d.md section 8): they
## walk there (purpose MUSTER) and stay until ReleaseCommand sends them back or the team leaves.
## Refused for someone unknown, not arrived, out with a team or injured (the rules of
## ExpeditionRules.person_error).
## Bible: docs/content/base-3d.md section 8

## The command's stable type id.
const TYPE: StringName = &"muster"

## Id of the person called.
var person_id: StringName = &""


## A command calling [param person] to the Gate Room.
static func create(person: StringName) -> MusterCommand:
	var command := MusterCommand.new()
	command.person_id = person
	return command


## Rebuilds a command from its to_dict() [param data]; &"malformed_command" without a string
## "person_id".
static func from_dict(data: Dictionary) -> Result:
	var person: Variant = data.get("person_id")
	if not person is String:
		return Result.fail(&"malformed_command", "%s needs a string person_id" % TYPE)
	return Result.ok(create(StringName(str(person))))


## Returns &"muster".
func get_type() -> StringName:
	return TYPE


## Refuses someone who cannot join a team (ExpeditionRules.person_error). A lent soldier is
## billeted off the base and never walks, so calling one does nothing.
func validate(state: GameState) -> CommandResult:
	var error: StringName = ExpeditionRules.person_error(state, person_id)
	if not error.is_empty():
		return CommandResult.fail(error)
	return CommandResult.ok()


## Calls the person.
func apply(state: GameState) -> void:
	MusterRules.call_team(state, [person_id])


## Returns JSON-safe data: type and person_id.
func to_dict() -> Dictionary:
	return {"type": String(TYPE), "person_id": String(person_id)}
