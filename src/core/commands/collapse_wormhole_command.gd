class_name CollapseWormholeCommand
extends Command
## Closes a wormhole that strain has brought to its limit (InstabilityRules) while the clock is
## held: the portal view submits it once the passage that did it has been seen. Posts
## wormhole_closed(&"unstable").
## Bible: docs/bible/game-design.md#time-real-time-with-pause

## The command's stable type id.
const TYPE: StringName = &"collapse_wormhole"


## Rebuilds the command from {"type"}.
static func from_dict(_data: Dictionary) -> Result:
	return Result.ok(CollapseWormholeCommand.new())


## Returns &"collapse_wormhole".
func get_type() -> StringName:
	return TYPE


## Rejects what CloseWormholeCommand does (no open wormhole, a conversation over it), and a
## wormhole that is not collapsing (&"stable").
func validate(state: GameState) -> CommandResult:
	var check: CommandResult = CloseWormholeCommand.new().validate(state)
	if not check.is_ok:
		return check
	if not InstabilityRules.is_collapsing(state):
		return CommandResult.fail(&"stable")
	return CommandResult.ok()


## Closes the wormhole.
func apply(state: GameState) -> void:
	RingControl.close(state.gate)
	state.events.post(&"wormhole_closed", [InstabilityRules.REASON])


## Returns JSON-safe data: just the type.
func to_dict() -> Dictionary:
	return {"type": String(TYPE)}
