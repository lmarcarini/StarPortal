class_name RemoveRoomDoorCommand
extends Command
## Removes a door of a room (M16-02). Free and instant, allowed while paused; removing the
## last door is allowed (the room then has NO WAY IN). A blast upgrade still building refunds
## 75% like a cancelled bulkhead. Posts room_doors_changed(room id).
## Bible: docs/content/base-3d.md section 5

## The command's stable type id.
const TYPE: StringName = &"remove_room_door"

## Id of the room.
var room_id: StringName = &""
## The room's own cell the door is in.
var cell: Vector2i = Vector2i.ZERO
## Side of the cell, 0..3 in RoomDoorState.STEPS order.
var side: int = 0


## A command removing the door of [param room] at [param at] on [param on_side].
static func create(room: StringName, at: Vector2i, on_side: int) -> RemoveRoomDoorCommand:
	var command := RemoveRoomDoorCommand.new()
	command.room_id = room
	command.cell = at
	command.side = on_side
	return command


## Rebuilds the command from {"type", "room_id", "cell", "side"}.
static func from_dict(data: Dictionary) -> Result:
	if not (data.get("room_id") is String and RoomState.is_cell(data.get("cell"))):
		return Result.fail(&"malformed_command", "%s needs room_id and cell" % TYPE)
	if not (RoomState.is_count(data.get("side")) and data["side"] <= 3):
		return Result.fail(&"malformed_command", "%s needs side 0..3" % TYPE)
	var id: String = data["room_id"]
	return Result.ok(
		create(
			StringName(id), RoomState.read_cell(data["cell"]), RoomState.read_count(data["side"])
		)
	)


## Returns &"remove_room_door".
func get_type() -> StringName:
	return TYPE


## Rejects &"no_such_room" and &"no_door" (no door on that edge).
func validate(state: GameState) -> CommandResult:
	var room: RoomState = state.base.find_room(room_id)
	if room == null:
		return CommandResult.fail(&"no_such_room")
	if room.find_door(cell, side) == null:
		return CommandResult.fail(&"no_door")
	return CommandResult.ok()


## Removes the door.
func apply(state: GameState) -> void:
	var room: RoomState = state.base.find_room(room_id)
	var door: RoomDoorState = room.find_door(cell, side)
	room.doors.erase(door)
	if door.build_ticks_left > 0 and door.paid_k > 0:
		state.budget.credit(door.paid_k * DoorRules.CANCEL_REFUND_PERCENT / 100)
		state.events.post(&"budget_changed", [state.budget.funds_k])
	state.events.post(&"room_doors_changed", [room_id])


## Returns JSON-safe data.
func to_dict() -> Dictionary:
	return {
		"type": String(TYPE), "room_id": String(room_id), "cell": [cell.x, cell.y], "side": side
	}
