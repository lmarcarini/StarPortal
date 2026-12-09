class_name AddRoomDoorCommand
extends Command
## Adds a plain door to a room on an edge between one of its cells and a hall (M16-02). Free
## and instant, allowed while paused. Posts room_doors_changed(room id).
## Bible: docs/content/base-3d.md section 5

## The command's stable type id.
const TYPE: StringName = &"add_room_door"

## Id of the room.
var room_id: StringName = &""
## The room's own cell the door is in.
var cell: Vector2i = Vector2i.ZERO
## Side of the cell, 0..3 in RoomDoorState.STEPS order.
var side: int = 0


## A command adding a door to [param room] at [param at] on [param on_side].
static func create(room: StringName, at: Vector2i, on_side: int) -> AddRoomDoorCommand:
	var command := AddRoomDoorCommand.new()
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


## Returns &"add_room_door".
func get_type() -> StringName:
	return TYPE


## Rejects &"no_such_room" and RoomDoors.add_error()'s reasons.
func validate(state: GameState) -> CommandResult:
	var room: RoomState = state.base.find_room(room_id)
	if room == null:
		return CommandResult.fail(&"no_such_room")
	var error: StringName = RoomDoors.add_error(state.base, state.room_defs, room, cell, side)
	if not error.is_empty():
		return CommandResult.fail(error)
	return CommandResult.ok()


## Adds the door.
func apply(state: GameState) -> void:
	var room: RoomState = state.base.find_room(room_id)
	room.doors.append(RoomDoorState.create(cell, side))
	state.events.post(&"room_doors_changed", [room_id])


## Returns JSON-safe data.
func to_dict() -> Dictionary:
	return {
		"type": String(TYPE), "room_id": String(room_id), "cell": [cell.x, cell.y], "side": side
	}
