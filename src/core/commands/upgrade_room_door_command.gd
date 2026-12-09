class_name UpgradeRoomDoorCommand
extends Command
## Upgrades a plain room door to a blast door (M16-03): pays the bulkhead's price and starts
## it; the ConstructionSystem finishes it (the door stays open meanwhile). The Gate Room's
## doors cannot be upgraded. Posts room_doors_changed(room id) and budget_changed.
## Bible: docs/content/base-3d.md section 5

## The command's stable type id.
const TYPE: StringName = &"upgrade_room_door"

## Id of the room.
var room_id: StringName = &""
## The room's own cell the door is in.
var cell: Vector2i = Vector2i.ZERO
## Side of the cell, 0..3 in RoomDoorState.STEPS order.
var side: int = 0


## A command upgrading the door of [param room] at [param at] on [param on_side].
static func create(room: StringName, at: Vector2i, on_side: int) -> UpgradeRoomDoorCommand:
	var command := UpgradeRoomDoorCommand.new()
	command.room_id = room
	command.cell = at
	command.side = on_side
	return command


## Rebuilds the command from {"type", "room_id", "cell", "side"}.
static func from_dict(data: Dictionary) -> Result:
	var parts: Result = RoomDoorEdge.read(data, TYPE)
	if not parts.is_ok:
		return parts
	var room: StringName = parts.value[0]
	var at: Vector2i = parts.value[1]
	var on_side: int = parts.value[2]
	return Result.ok(create(room, at, on_side))


## Returns &"upgrade_room_door".
func get_type() -> StringName:
	return TYPE


## Rejects &"no_such_room", &"no_door" and RoomBlast.upgrade_error()'s reasons.
func validate(state: GameState) -> CommandResult:
	var room: RoomState = state.base.find_room(room_id)
	if room == null:
		return CommandResult.fail(&"no_such_room")
	var door: RoomDoorState = room.find_door(cell, side)
	if door == null:
		return CommandResult.fail(&"no_door")
	var error: StringName = RoomBlast.upgrade_error(state, room, door)
	if error == &"needs_research":
		return CommandResult.fail(error, "blast_doors")
	if not error.is_empty():
		return CommandResult.fail(error)
	return CommandResult.ok()


## Pays and starts the upgrade, open.
func apply(state: GameState) -> void:
	var door: RoomDoorState = state.base.find_room(room_id).find_door(cell, side)
	door.kind = RoomDoorState.Kind.BLAST
	door.mode = RoomDoorState.Mode.OPEN
	door.build_ticks_left = maxi(1, state.balance.door_build_ticks)
	door.paid_k = state.balance.door_cost_k
	state.budget.spend(door.paid_k)
	state.events.post(&"room_doors_changed", [room_id])
	state.events.post(&"budget_changed", [state.budget.funds_k])


## Returns JSON-safe data.
func to_dict() -> Dictionary:
	return RoomDoorEdge.write(TYPE, room_id, cell, side)
