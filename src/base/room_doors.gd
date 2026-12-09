class_name RoomDoors
extends RefCounted
## Pure rules of room doors (M16-02): where a door may stand, the placing rule that gives a
## room its first door, and the load-time pass for rooms saved without doors. A door is on an
## edge between a cell of a non-hall room and a cell of a hall (BasePaths.HALLS); halls have no
## doors. Halls count when they are only sites, so doors are assigned as soon as a room or
## hall is placed. Edge order is fixed: the room's cells row by row (y, then x), then sides in
## RoomDoorState.STEPS order (RIGHT, LEFT, DOWN, UP).
## Bible: docs/content/base-3d.md section 5

## No edge, as returned by first_edge().
const NO_EDGE: Vector3i = Vector3i(-1, -1, -1)


## True when [param def_id] is a hall (corridor, lift, stairs): it has no doors.
static func is_hall(def_id: StringName) -> bool:
	return BasePaths.HALLS.has(def_id)


## Every cell (x, y, level) covered by a hall of [param base], built or not.
static func hall_cells(base: BaseState, defs: Dictionary) -> Dictionary[Vector3i, bool]:
	var cells: Dictionary[Vector3i, bool] = {}
	for room: RoomState in base.rooms:
		if not is_hall(room.def_id):
			continue
		for cell: Vector2i in _cells_of(room, defs):
			cells[Vector3i(cell.x, cell.y, room.level)] = true
	return cells


## The first edge of [param room] whose outside cell is in [param halls]: Vector3i(cell x,
## cell y, side), or NO_EDGE. A hall has none.
static func first_edge(
	room: RoomState, defs: Dictionary, halls: Dictionary[Vector3i, bool]
) -> Vector3i:
	if is_hall(room.def_id):
		return NO_EDGE
	for cell: Vector2i in _cells_of(room, defs):
		for side: int in RoomDoorState.STEPS.size():
			var out: Vector2i = cell + RoomDoorState.STEPS[side]
			if halls.has(Vector3i(out.x, out.y, room.level)):
				return Vector3i(cell.x, cell.y, side)
	return NO_EDGE


## Gives each room of [param placed] that is not a hall and has no door its first door, and
## each non-hall room with no door touching a hall of [param placed] its first door too.
## Returns the rooms that got a door, in base order.
static func assign_placed(
	base: BaseState, defs: Dictionary, placed: Array[RoomState]
) -> Array[RoomState]:
	var candidates: Dictionary[StringName, bool] = {}
	var halls: Dictionary[Vector3i, bool] = hall_cells(base, defs)
	for room: RoomState in placed:
		if is_hall(room.def_id):
			for near: RoomState in BaseRules.neighbours(base, defs, room):
				candidates[near.id] = true
		else:
			candidates[room.id] = true
	return _assign(base, defs, halls, candidates, false)


## The load-time pass: every room with doors_pending and no door gets its first door; the flag
## is cleared. Returns the rooms that got one. Call once after the whole base is loaded.
static func settle_loaded(base: BaseState, defs: Dictionary) -> Array[RoomState]:
	var candidates: Dictionary[StringName, bool] = {}
	for room: RoomState in base.rooms:
		if room.doors_pending:
			candidates[room.id] = true
	return _assign(base, defs, hall_cells(base, defs), candidates, true)


## Posts room_doors_changed for each of [param rooms] (as returned by assign_placed()).
static func post_assigned(state: GameState, rooms: Array[RoomState]) -> void:
	for room: RoomState in rooms:
		state.events.post(&"room_doors_changed", [room.id])


## Why a door cannot be added to [param room] at [param cell] on [param side]: &"not_room_cell",
## &"bad_side", &"hall_has_no_doors", &"not_a_hall_edge" or &"door_exists"; &"" when it can.
static func add_error(
	base: BaseState, defs: Dictionary, room: RoomState, cell: Vector2i, side: int
) -> StringName:
	if side < 0 or side >= RoomDoorState.STEPS.size():
		return &"bad_side"
	if is_hall(room.def_id):
		return &"hall_has_no_doors"
	if not _cells_of(room, defs).has(cell):
		return &"not_room_cell"
	var out: Vector2i = cell + RoomDoorState.STEPS[side]
	if not hall_cells(base, defs).has(Vector3i(out.x, out.y, room.level)):
		return &"not_a_hall_edge"
	if room.find_door(cell, side) != null:
		return &"door_exists"
	return &""


## Removes the doors of [param state]'s rooms whose outside cell is no longer a hall (a hall or
## room was demolished or cancelled), posting room_doors_changed for each room that lost one.
## A room left with no door shows NO WAY IN; nothing is re-assigned.
static func drop_dead(state: GameState) -> void:
	var halls: Dictionary[Vector3i, bool] = hall_cells(state.base, state.room_defs)
	for room: RoomState in state.base.rooms:
		var lost: bool = false
		for door: RoomDoorState in room.doors.duplicate():
			var out: Vector2i = door.outside()
			if not halls.has(Vector3i(out.x, out.y, room.level)):
				room.doors.erase(door)
				lost = true
		if lost:
			state.events.post(&"room_doors_changed", [room.id])


## The built rooms of [param base] with no door (NO WAY IN), in base order.
static func rooms_without_way_in(base: BaseState) -> Array[RoomState]:
	var found: Array[RoomState] = []
	for room: RoomState in base.rooms:
		if room.is_built() and has_no_way_in(room):
			found.append(room)
	return found


## True when [param room] has no door (the NO WAY IN case), for a non-hall room.
static func has_no_way_in(room: RoomState) -> bool:
	return not is_hall(room.def_id) and room.doors.is_empty()


static func _assign(
	base: BaseState,
	defs: Dictionary,
	halls: Dictionary[Vector3i, bool],
	candidates: Dictionary[StringName, bool],
	clear_pending: bool
) -> Array[RoomState]:
	var given: Array[RoomState] = []
	for room: RoomState in base.rooms:
		if not candidates.has(room.id):
			continue
		if clear_pending:
			room.doors_pending = false
		if not room.doors.is_empty():
			continue
		var edge: Vector3i = first_edge(room, defs, halls)
		if edge != NO_EDGE:
			room.doors.append(RoomDoorState.create(Vector2i(edge.x, edge.y), edge.z))
			given.append(room)
	return given


static func _cells_of(room: RoomState, defs: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var def: RoomDef = defs.get(room.def_id)
	if def == null:
		return cells
	var area: Rect2i = BaseRules.footprint(room, def)
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			cells.append(Vector2i(x, y))
	return cells
