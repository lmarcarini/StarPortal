class_name RoomIndex
extends RefCounted
## The rooms of a base by RoomDef id, for rules that ask on every tick about a few rooms of one
## kind: a dug base holds far more corridor cells than rooms. Memory only, never saved; gathered
## again when a room is added or removed. Switches, build state and staff are read live.
## Bible: technical-architecture.md#simulation-clock-and-commands

static var _base_id: int = 0
static var _rooms_hash: int = 0
static var _by_def: Dictionary[StringName, Array] = {}
static var _with_doors: Array[RoomState] = []


## Every room of [param base] of [param def_id], built or not, in base order. Read only.
static func of_def(base: BaseState, def_id: StringName) -> Array[RoomState]:
	_refresh(base)
	if not _by_def.has(def_id):
		_by_def[def_id] = _gather(base, def_id)
	return _by_def[def_id]


## The rooms of [param base] that may have room doors, in base order: all but the halls, which
## never have any (RoomDoors). Read only.
static func not_halls(base: BaseState) -> Array[RoomState]:
	_refresh(base)
	return _with_doors


static func _refresh(base: BaseState) -> void:
	var rooms_hash: int = base.rooms.hash()
	if _base_id == base.get_instance_id() and _rooms_hash == rooms_hash:
		return
	_base_id = base.get_instance_id()
	_rooms_hash = rooms_hash
	_by_def.clear()
	_with_doors = []
	for room: RoomState in base.rooms:
		if not BasePaths.HALLS.has(room.def_id):
			_with_doors.append(room)


static func _gather(base: BaseState, def_id: StringName) -> Array[RoomState]:
	var found: Array[RoomState] = []
	for room: RoomState in base.rooms:
		if room.def_id == def_id:
			found.append(room)
	return found
