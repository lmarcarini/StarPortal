class_name RoomDoorEdge
extends RefCounted
## Reading and writing the {"type", "room_id", "cell", "side"} shape the room door commands
## share (M16-03).
## Bible: docs/content/base-3d.md section 5


## Reads [param data] as [room id (StringName), cell (Vector2i), side (int)], or a
## &"malformed_command" failure naming [param type].
static func read(data: Dictionary, type: StringName) -> Result:
	if not (data.get("room_id") is String and RoomState.is_cell(data.get("cell"))):
		return Result.fail(&"malformed_command", "%s needs room_id and cell" % type)
	if not (RoomState.is_count(data.get("side")) and data["side"] <= 3):
		return Result.fail(&"malformed_command", "%s needs side 0..3" % type)
	var id: String = data["room_id"]
	return Result.ok(
		[StringName(id), RoomState.read_cell(data["cell"]), RoomState.read_count(data["side"])]
	)


## JSON-safe data of a command of [param type] on that door edge.
static func write(type: StringName, room_id: StringName, cell: Vector2i, side: int) -> Dictionary:
	return {
		"type": String(type), "room_id": String(room_id), "cell": [cell.x, cell.y], "side": side
	}
