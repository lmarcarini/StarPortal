class_name WorkOnRequestCommand
extends Command
## The player moves the ACTIVE request [member uid] between ACCEPTED and IN PROGRESS on the
## request board (owner, 2026-12-16). Only a marker for the board: it changes no rule, and
## there is no limit on how many requests are in progress.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## The command's stable type id.
const TYPE: StringName = &"work_on_request"

## Uid of the request instance.
var uid: int = 0
## True to mark it in progress, false to move it back to accepted.
var on: bool = true


## Returns a command that sets the in-progress mark of [param request_uid] to [param value].
static func create(request_uid: int, value: bool = true) -> WorkOnRequestCommand:
	var command := WorkOnRequestCommand.new()
	command.uid = request_uid
	command.on = value
	return command


## Rebuilds the command from {"type", "uid", "on"}.
static func from_dict(data: Dictionary) -> Result:
	if not SaveFields.is_tick(data.get("uid")) or not data.get("on") is bool:
		return Result.fail(&"malformed_command", "%s needs a uid and a bool 'on'" % TYPE)
	var value: bool = data["on"] == true
	return Result.ok(create(SaveFields.read_int(data["uid"]), value))


## Returns &"work_on_request".
func get_type() -> StringName:
	return TYPE


## Rejects with &"no_such_request" or &"not_active".
func validate(state: GameState) -> CommandResult:
	var record: RequestRecord = RequestRules.find(state, uid)
	if record == null:
		return CommandResult.fail(&"no_such_request")
	if record.state != RequestRecord.RequestState.ACTIVE:
		return CommandResult.fail(&"not_active")
	return CommandResult.ok()


## Sets the record's worked_on mark.
func apply(state: GameState) -> void:
	RequestRules.find(state, uid).worked_on = on


## Returns JSON-safe data.
func to_dict() -> Dictionary:
	return {"type": String(TYPE), "uid": uid, "on": on}
