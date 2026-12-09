class_name OrderMissionCommand
extends Command
## Orders a mission from a closed gate (M4.9-12): the base dials [member address] (at once, or
## when charged), sends the team picked with the order (M9) once the wormhole opens and closes
## it once they are through (MissionOrderSystem). Refused if the gate is busy, the charge is
## short for the dial plus ten minutes open, the team is refused (ExpeditionRules.team_error, a
## team out, Expeditions locked), or an incursion is on.
## Bible: docs/content/interface-rethink.md section 4 (Gate, A mission order);
## docs/content/m9-expeditions-first.md section 8

## The command's stable type id.
const TYPE: StringName = &"order_mission"

## The address to dial.
var address: GateAddress = null
## The world the address opens to.
var world_id: StringName = &""
## The team to send.
var pick: TeamPick = TeamPick.new()
## Wait for the charge instead of refusing.
var when_charged: bool = false


## A command dialling [param target] (to [param world]) for [param team].
static func create(
	target: GateAddress, world: StringName, team: TeamPick, wait: bool = false
) -> OrderMissionCommand:
	var command: OrderMissionCommand = OrderMissionCommand.new()
	command.address = GateAddress.from_dict(target.to_dict())
	command.world_id = world
	command.pick = team.duplicate()
	command.when_charged = wait
	return command


## Rebuilds the command from {"address", "world_id", "pick", "when_charged"}.
static func from_dict(data: Dictionary) -> Result:
	var read: Result = DialCommand.read_address(data.get("address"), TYPE)
	if not read.is_ok:
		return read
	if not data.get("world_id") is String:
		return Result.fail(&"malformed_command", "order_mission needs a world")
	var pick_read: Result = TeamPick.from_dict(data.get("pick"))
	if not pick_read.is_ok:
		return pick_read
	var target: GateAddress = read.value
	var team: TeamPick = pick_read.value
	var wait: bool = data.get("when_charged", false) == true
	return Result.ok(create(target, StringName(str(data["world_id"])), team, wait))


## Returns &"order_mission".
func get_type() -> StringName:
	return TYPE


## Rejects with the order's refusal or the team's.
func validate(state: GameState) -> CommandResult:
	var why: StringName = MissionOrderRules.refusal(state, address, when_charged)
	if why != &"":
		return CommandResult.fail(why)
	if not ExpeditionUnlock.is_unlocked(state):
		return CommandResult.fail(ExpeditionRules.LOCKED)
	if state.expeditions.is_out_at(world_id):
		return CommandResult.fail(ExpeditionRules.TEAM_THERE)
	var error: StringName = ExpeditionRules.team_error(state, pick)
	if error.is_empty():
		error = ExpeditionRules.target_error(state, world_id, pick)
	if not error.is_empty():
		return CommandResult.fail(error)
	if pick.long_stay and not ResearchPerks.has(state, ResearchPerks.FIELD_CAMP):
		return CommandResult.fail(&"needs_research", "field_camp")
	return CommandResult.ok()


## Holds the team, calls it to the Gate Room and starts the order (dialling at once when the
## charge is there and the team has gathered).
func apply(state: GameState) -> void:
	var order: MissionOrder = state.expeditions.order
	order.world_id = world_id
	order.address = GateAddress.from_dict(address.to_dict())
	order.pick = pick.duplicate()
	order.reason = &""
	order.enter(MissionOrder.Phase.WAIT_CHARGE, state.clock.tick)
	MusterRules.call_team(state, pick.ids())
	MissionOrderSystem.try_dial(state)
	state.events.post(&"mission_ordered", [order.world_id])


## Returns JSON-safe data.
func to_dict() -> Dictionary:
	return {
		"type": String(TYPE),
		"address": address.to_dict(),
		"world_id": String(world_id),
		"pick": pick.to_dict(),
		"when_charged": when_charged,
	}
