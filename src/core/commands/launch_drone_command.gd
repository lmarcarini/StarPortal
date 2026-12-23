class_name LaunchDroneCommand
extends Command
## While a wormhole is open, sends the Drone from the bay through it (M11-04,
## docs/content/location-record.md section 4, Steps 2 and 3). The flight takes no game time
## (2026-12-13): it is flown at once (DroneFlightEffects.fly). Posts drone_launched(world id),
## then drone_landed or drone_lost. Once the Drone is back (or lost) the flight has strained the
## wormhole (InstabilityRules), which may now collapse.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)

## The command's stable type id.
const TYPE: StringName = &"launch_drone"


## Rebuilds the command from {"type"}.
static func from_dict(_data: Dictionary) -> Result:
	return Result.ok(LaunchDroneCommand.new())


## Returns &"launch_drone".
func get_type() -> StringName:
	return TYPE


## Rejects without a built Drone bay (&"no_bay"), with no wormhole open (&"no_wormhole"), on an
## incoming wormhole (&"incoming_lock"), on a collapsing one (&"collapsing") and with no Drone in
## the bay (&"bay_empty": lost and being rebuilt, or never rebuilt).
func validate(state: GameState) -> CommandResult:
	if not DroneRules.has_bay(state):
		return CommandResult.fail(&"no_bay")
	if state.gate.mode != GateState.RingMode.LOCKED:
		return CommandResult.fail(&"no_wormhole")
	if state.gate.is_incoming_lock():
		return CommandResult.fail(&"incoming_lock")
	if InstabilityRules.is_collapsing(state):
		return CommandResult.fail(InstabilityRules.COLLAPSING)
	if state.probes.rack <= 0:
		return CommandResult.fail(&"bay_empty")
	return CommandResult.ok()


## Takes the Drone from the bay and flies it over the connected world.
func apply(state: GameState) -> void:
	var world_id: StringName = state.gate.connected_world_id
	state.probes.rack -= 1
	state.events.post(&"drone_launched", [world_id])
	DroneFlightEffects.fly(state, world_id)
	InstabilityRules.strain_by_drone(state)


## Returns JSON-safe data: just the type.
func to_dict() -> Dictionary:
	return {"type": String(TYPE)}
