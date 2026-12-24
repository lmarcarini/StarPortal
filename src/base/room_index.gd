class_name RoomIndex
extends RefCounted
## The rooms of a base by RoomDef id, for rules that ask on every tick about a few rooms of one
## kind: a dug base holds far more corridor cells than rooms. Memory only, never saved; gathered
## again when a room is added or removed. Switches, build state and staff are read live.
## Bible: technical-architecture.md#simulation-clock-and-commands

static var _base_id: int = 0
static var _rooms_hash: int = 0
static var _by_def: Dictionary[StringName, Array] = {}


## Every room of [param base] of [param def_id], built or not, in base order. Read only.
static func of_def(base: BaseState, def_id: StringName) -> Array[RoomState]:
	var rooms_hash: int = base.rooms.hash()
	if _base_id != base.get_instance_id() or _rooms_hash != rooms_hash:
		_base_id = base.get_instance_id()
		_rooms_hash = rooms_hash
		_by_def.clear()
	if not _by_def.has(def_id):
		_by_def[def_id] = _gather(base, def_id)
	return _by_def[def_id]


static func _gather(base: BaseState, def_id: StringName) -> Array[RoomState]:
	var found: Array[RoomState] = []
	for room: RoomState in base.rooms:
		if room.def_id == def_id:
			found.append(room)
	return found
