class_name MoveRoomDoorCommand
extends Command
## Moves a door of a room to another edge of the same room between one of its cells and a hall
## (owner playtest 2026-12-09): the door keeps everything it is (plain or blast, open or sealed,
## building, its plating). Free and instant, allowed while paused. Posts
## room_doors_changed(room id).
## Bible: docs/content/base-3d.md section 5

## The command's stable type id.
const TYPE: StringName = &"move_room_door"

## Id of the room.
var room_id: StringName = &""
## The cell and side the door is on now.
var cell: Vector2i = Vector2i.ZERO
var side: int = 0
## The cell and side it moves to.
var to_cell: Vector2i = Vector2i.ZERO
var to_side: int = 0


## A command moving the door of [param room] on [param from] (Vector3i(cell x, y, side)) to
## [param to] (the same form).
static func create(room: StringName, from: Vector3i, to: Vector3i) -> MoveRoomDoorCommand:
	var command := MoveRoomDoorCommand.new()
	command.room_id = room
	command.cell = Vector2i(from.x, from.y)
	command.side = from.z
	command.to_cell = Vector2i(to.x, to.y)
	command.to_side = to.z
	return command


## Rebuilds the command from {"type", "room_id", "cell", "side", "to_cell", "to_side"}.
static func from_dict(data: Dictionary) -> Result:
	if not (data.get("room_id") is String and RoomState.is_cell(data.get("cell"))):
		return Result.fail(&"malformed_command", "%s needs room_id and cell" % TYPE)
	if not RoomState.is_cell(data.get("to_cell")):
		return Result.fail(&"malformed_command", "%s needs to_cell" % TYPE)
	for key: String in ["side", "to_side"]:
		if not (RoomState.is_count(data.get(key)) and data[key] <= 3):
			return Result.fail(&"malformed_command", "%s needs %s 0..3" % [TYPE, key])
	var from: Vector2i = RoomState.read_cell(data["cell"])
	var to: Vector2i = RoomState.read_cell(data["to_cell"])
	var id: String = data["room_id"]
	return Result.ok(
		create(
			StringName(id),
			Vector3i(from.x, from.y, RoomState.read_count(data["side"])),
			Vector3i(to.x, to.y, RoomState.read_count(data["to_side"]))
		)
	)


## Returns &"move_room_door".
func get_type() -> StringName:
	return TYPE


## Rejects &"no_such_room", &"no_door" (no door on the first edge) and RoomDoors.add_error()'s
## reasons for the new edge.
func validate(state: GameState) -> CommandResult:
	var room: RoomState = state.base.find_room(room_id)
	if room == null:
		return CommandResult.fail(&"no_such_room")
	if room.find_door(cell, side) == null:
		return CommandResult.fail(&"no_door")
	var error: StringName = RoomDoors.add_error(state.base, state.room_defs, room, to_cell, to_side)
	if not error.is_empty():
		return CommandResult.fail(error)
	return CommandResult.ok()


## Moves the door.
func apply(state: GameState) -> void:
	var room: RoomState = state.base.find_room(room_id)
	var door: RoomDoorState = room.find_door(cell, side)
	door.cell = to_cell
	door.side = to_side
	state.events.post(&"room_doors_changed", [room_id])


## Returns JSON-safe data.
func to_dict() -> Dictionary:
	return {
		"type": String(TYPE),
		"room_id": String(room_id),
		"cell": [cell.x, cell.y],
		"side": side,
		"to_cell": [to_cell.x, to_cell.y],
		"to_side": to_side,
	}
