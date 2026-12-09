class_name SetRoomDoorCommand
extends Command
## Seals or opens a built blast room door (M16-03), also while paused. Opening clears any
## breach progress. Posts room_doors_changed(room id).
## Bible: docs/content/base-3d.md section 5

## The command's stable type id.
const TYPE: StringName = &"set_room_door"

## Id of the room.
var room_id: StringName = &""
## The room's own cell the door is in.
var cell: Vector2i = Vector2i.ZERO
## Side of the cell, 0..3 in RoomDoorState.STEPS order.
var side: int = 0
## OPEN or SEALED.
var mode: RoomDoorState.Mode = RoomDoorState.Mode.OPEN


## A command setting the door of [param room] at [param at] on [param on_side] to [param to_mode].
static func create(
	room: StringName, at: Vector2i, on_side: int, to_mode: RoomDoorState.Mode
) -> SetRoomDoorCommand:
	var command := SetRoomDoorCommand.new()
	command.room_id = room
	command.cell = at
	command.side = on_side
	command.mode = to_mode
	return command


## Rebuilds the command from {"type", "room_id", "cell", "side", "mode"}.
static func from_dict(data: Dictionary) -> Result:
	var parts: Result = RoomDoorEdge.read(data, TYPE)
	if not parts.is_ok:
		return parts
	if not StateNames.is_name(RoomDoorState.MODE_NAMES, data.get("mode")):
		return Result.fail(&"malformed_command", "%s needs mode open or sealed" % TYPE)
	var to_mode: RoomDoorState.Mode = (
		StateNames.read(RoomDoorState.MODE_NAMES, data["mode"]) as RoomDoorState.Mode
	)
	var room: StringName = parts.value[0]
	var at: Vector2i = parts.value[1]
	var on_side: int = parts.value[2]
	return Result.ok(create(room, at, on_side, to_mode))


## Returns &"set_room_door".
func get_type() -> StringName:
	return TYPE


## Rejects &"no_such_room", &"no_door", &"not_blast" (a plain door) and &"not_built".
func validate(state: GameState) -> CommandResult:
	var room: RoomState = state.base.find_room(room_id)
	if room == null:
		return CommandResult.fail(&"no_such_room")
	var door: RoomDoorState = room.find_door(cell, side)
	if door == null:
		return CommandResult.fail(&"no_door")
	if door.kind != RoomDoorState.Kind.BLAST:
		return CommandResult.fail(&"not_blast")
	if door.build_ticks_left > 0:
		return CommandResult.fail(&"not_built")
	return CommandResult.ok()


## Sets the mode.
func apply(state: GameState) -> void:
	var door: RoomDoorState = state.base.find_room(room_id).find_door(cell, side)
	door.mode = mode
	if mode == RoomDoorState.Mode.OPEN:
		door.breach_ticks = 0
	state.events.post(&"room_doors_changed", [room_id])


## Returns JSON-safe data.
func to_dict() -> Dictionary:
	var data: Dictionary = RoomDoorEdge.write(TYPE, room_id, cell, side)
	data["mode"] = StateNames.write(RoomDoorState.MODE_NAMES, mode)
	return data
