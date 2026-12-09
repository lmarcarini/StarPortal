class_name ReleaseCommand
extends Command
## Sends a person called to the Gate Room (MusterCommand) back to work or rest (M16-07,
## docs/content/base-3d.md section 8). A team marked to leave that they belonged to is dropped.
## Someone not called is left as they are. Refused only for an unknown person.
## Bible: docs/content/base-3d.md section 8

## The command's stable type id.
const TYPE: StringName = &"release"

## Id of the person released.
var person_id: StringName = &""


## A command releasing [param person].
static func create(person: StringName) -> ReleaseCommand:
	var command := ReleaseCommand.new()
	command.person_id = person
	return command


## Rebuilds a command from its to_dict() [param data]; &"malformed_command" without a string
## "person_id".
static func from_dict(data: Dictionary) -> Result:
	var person: Variant = data.get("person_id")
	if not person is String:
		return Result.fail(&"malformed_command", "%s needs a string person_id" % TYPE)
	return Result.ok(create(StringName(str(person))))


## Returns &"release".
func get_type() -> StringName:
	return TYPE


## Refuses an unknown person (&"unknown_person").
func validate(state: GameState) -> CommandResult:
	if state.staff.find_person(person_id) == null:
		return CommandResult.fail(StaffRules.UNKNOWN_PERSON)
	return CommandResult.ok()


## Releases the person.
func apply(state: GameState) -> void:
	MusterRules.release(state, [person_id])


## Returns JSON-safe data: type and person_id.
func to_dict() -> Dictionary:
	return {"type": String(TYPE), "person_id": String(person_id)}
