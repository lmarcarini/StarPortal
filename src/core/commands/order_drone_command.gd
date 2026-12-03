class_name OrderDroneCommand
extends Command
## Rebuilds a lost Drone in the Workshop (M11-04; the MOTH's reorder, M4c-20):
## DroneRules.REBUILD_COST_K, back in the bay after DroneRules.REBUILD_TICKS. Posts
## budget_changed.
## Bible: docs/content/location-record.md section 4 (Step 3: loss); m4c-incursions.md section 6

## The command's stable type id.
const TYPE: StringName = &"order_drone"


## Rebuilds the command from {"type"}.
static func from_dict(_data: Dictionary) -> Result:
	return Result.ok(OrderDroneCommand.new())


## Returns &"order_drone".
func get_type() -> StringName:
	return TYPE


## Rejects without a built Drone bay (&"no_bay"), when the base already has its Drone, in the
## bay, out or being rebuilt (&"bay_full"), and with too little money (&"insufficient_funds").
func validate(state: GameState) -> CommandResult:
	if not DroneRules.has_bay(state):
		return CommandResult.fail(&"no_bay")
	if DroneRules.owned(state) >= DroneRules.BAY_SIZE:
		return CommandResult.fail(&"bay_full")
	var funds_error: StringName = state.budget.spend_error(DroneRules.REBUILD_COST_K)
	if not funds_error.is_empty():
		return CommandResult.fail(funds_error)
	return CommandResult.ok()


## Pays and starts the rebuild.
func apply(state: GameState) -> void:
	state.budget.spend(DroneRules.REBUILD_COST_K)
	state.probes.reorders.append(state.clock.tick + DroneRules.REBUILD_TICKS)
	state.events.post(&"budget_changed", [state.budget.funds_k])


## Returns JSON-safe data.
func to_dict() -> Dictionary:
	return {"type": String(TYPE)}
