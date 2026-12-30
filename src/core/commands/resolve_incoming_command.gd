class_name ResolveIncomingCommand
extends Command
## The eighth seal of the waiting call has locked in the portal view: whoever dialled is through,
## or shut out by the closed Shutter (IncomingCalls.resolve).
## Bible: docs/content/interface-rethink.md section 4 (Gate, Incoming calls)

## The command's stable type id.
const TYPE: StringName = &"resolve_incoming"


## Rebuilds a command from its to_dict() data; it has no fields, so it always succeeds.
@warning_ignore("unused_parameter")
static func from_dict(data: Dictionary) -> Result:  # gdlint: ignore=unused-argument
	return Result.ok(ResolveIncomingCommand.new())


## Returns &"resolve_incoming".
func get_type() -> StringName:
	return TYPE


## Rejects with &"no_incoming" when no incoming wormhole waits.
func validate(state: GameState) -> CommandResult:
	return CommandResult.ok() if state.gate.has_incoming() else CommandResult.fail(&"no_incoming")


## Settles the call (IncomingCalls.resolve).
func apply(state: GameState) -> void:
	IncomingCalls.resolve(state)


## Returns JSON-safe data: just the type.
func to_dict() -> Dictionary:
	return {"type": String(TYPE)}
