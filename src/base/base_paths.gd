class_name BasePaths
extends RefCounted
## Walking paths over the base, pure (M4c-03; moved from the plan's staff tokens). Cells are
## walkable when a built room stands on them, damaged or not. A step inside one room is free;
## a step between two rooms needs one of them to be a corridor, lift or stairs (doors open
## onto those), so paths never cross a wall between two rooms. Lifts and stairs join the same
## cell on the levels above and below. A sealed blast door's cell cannot be entered unless
## doors are ignored. A step between a (non-hall) room cell and a hall cell is allowed only
## through a RoomDoorState on that edge (M16-02); a sealed BLAST room door blocks it, unless
## doors are ignored (the edge then still needs the door: ignoring doors ignores seals only).
## Neighbours are tried in a fixed order, so results are deterministic.
## Points are Vector3(cell x + 0.5, cell y + 0.5, level): cell centres, with the level.
## Bible: docs/content/m4c-incursions.md sections 3 and 4,
## docs/content/interface-pass.md section 5 (Staff walk)

## Room types a door opens onto, and that join levels.
const HALLS: Array[StringName] = [&"room_corridor", &"room_lift", &"room_stairs"]
const SHAFTS: Array[StringName] = [&"room_lift", &"room_stairs"]
## No door, as returned by first_sealed_door().
const NO_DOOR: Vector3i = Vector3i(-1, -1, -1)
## No edge, as returned by first_sealed_edge().
const NO_EDGE: Vector4i = Vector4i(-1, -1, -1, -1)
const _STEPS: Array[Vector2i] = RoomDoorState.STEPS

# Occupancy cache: rebuilt when the base, its room count or RoomState.revision changes.
static var _cached_base_id: int = 0
static var _cached_key: Vector2i = Vector2i(-1, -1)
static var _cached_cells: Dictionary[Vector3i, RoomState] = {}


## The path of cell centres from [param from] to [param to] (Vector3i: cell x, cell y,
## level) over [param base] with RoomDefs [param defs]; empty when there is none. With
## [param ignore_doors], sealed doors do not block.
static func find(
	base: BaseState, from: Vector3i, to: Vector3i, defs: Dictionary, ignore_doors: bool = false
) -> PackedVector3Array:
	var cells: Array[Vector3i] = _search(base, from, to, defs, ignore_doors)
	var points := PackedVector3Array()
	for step: Vector3i in cells:
		points.append(Vector3(step.x + 0.5, step.y + 0.5, step.z))
	return points


## The first sealed door on the shortest path from [param from] to [param to] if doors were
## ignored, or NO_DOOR when that path has none or there is no path at all. A sealed bulkhead
## is its own cell; a sealed BLAST room door is the cell entered through it (M16-03).
static func first_sealed_door(
	base: BaseState, from: Vector3i, to: Vector3i, defs: Dictionary
) -> Vector3i:
	var sealed: Dictionary[Vector3i, bool] = sealed_cells(base)
	var gates: Dictionary[Vector4i, bool] = room_door_edges(base, defs)
	var cells: Dictionary[Vector3i, RoomState] = occupancy(base, defs)
	var path: Array[Vector3i] = _search(base, from, to, defs, true)
	for index: int in path.size():
		if sealed.has(path[index]):
			return path[index]
		if index > 0 and gates.get(_edge_key(cells, path[index - 1], path[index]), false):
			return path[index]
	return NO_DOOR


## The first sealed BLAST room door on the shortest path from [param from] to [param to] if
## doors were ignored, as Vector4i(room cell x, y, level, side), or NO_EDGE.
static func first_sealed_edge(
	base: BaseState, from: Vector3i, to: Vector3i, defs: Dictionary
) -> Vector4i:
	var gates: Dictionary[Vector4i, bool] = room_door_edges(base, defs)
	var cells: Dictionary[Vector3i, RoomState] = occupancy(base, defs)
	var path: Array[Vector3i] = _search(base, from, to, defs, true)
	for index: int in range(1, path.size()):
		var key: Vector4i = _edge_key(cells, path[index - 1], path[index])
		if gates.get(key, false):
			return key
	return NO_EDGE


## Steps along the path from [param from] to [param to], or −1 when there is none.
static func walking_distance(
	base: BaseState, from: Vector3i, to: Vector3i, defs: Dictionary, ignore_doors: bool = false
) -> int:
	var cells: Array[Vector3i] = _search(base, from, to, defs, ignore_doors)
	return cells.size() - 1


## The cells of [param base]'s sealed blast doors.
static func sealed_cells(base: BaseState) -> Dictionary[Vector3i, bool]:
	var found: Dictionary[Vector3i, bool] = {}
	for door: DoorState in base.doors:
		if door.mode == DoorState.Mode.SEALED:
			found[Vector3i(door.cell.x, door.cell.y, door.level)] = true
	return found


## Every walkable cell (x, y, level) with the room on it; cached per base change.
static func occupancy(base: BaseState, defs: Dictionary) -> Dictionary[Vector3i, RoomState]:
	var key := Vector2i(RoomState.revision, base.rooms.size())
	if base.get_instance_id() == _cached_base_id and key == _cached_key:
		return _cached_cells
	var cells: Dictionary[Vector3i, RoomState] = {}
	for room: RoomState in base.rooms:
		var def: RoomDef = defs.get(room.def_id)
		if def == null or not room.is_built():
			continue
		var area: Rect2i = BaseRules.footprint(room, def)
		for y: int in range(area.position.y, area.end.y):
			for x: int in range(area.position.x, area.end.x):
				cells[Vector3i(x, y, room.level)] = room
	_cached_base_id = base.get_instance_id()
	_cached_key = key
	_cached_cells = cells
	return cells


## The ids of the built rooms people can walk to from [param from] in [param base], through any
## door, with the rooms whose id is in [param gone] taken out.
static func reachable_rooms(
	base: BaseState, from: Vector3i, defs: Dictionary, gone: Array[StringName]
) -> Dictionary[StringName, bool]:
	var cells: Dictionary[Vector3i, RoomState] = occupancy(base, defs).duplicate()
	for cell: Vector3i in cells.keys():
		if cells[cell].id in gone:
			cells.erase(cell)
	var found: Dictionary[StringName, bool] = {}
	if not cells.has(from):
		return found
	var gates: Dictionary[Vector4i, bool] = room_door_edges(base, defs)
	var seen: Dictionary[Vector3i, bool] = {from: true}
	var frontier: Array[Vector3i] = [from]
	while not frontier.is_empty():
		var cell: Vector3i = frontier.pop_back()
		found[cells[cell].id] = true
		for next: Vector3i in _neighbours(cells, cell, gates, true):
			if not seen.has(next):
				seen[next] = true
				frontier.append(next)
	return found


## True when taking [param removing] out of [param base] would leave a room people can walk to
## from the Gate Room today with no way there. Rooms already coming down count as gone.
static func cuts_off_a_room(base: BaseState, defs: Dictionary, removing: Array[RoomState]) -> bool:
	var gate: RoomState = BaseSpots.gate_room(base)
	if gate == null:
		return false
	var gone: Array[StringName] = []
	for room: RoomState in base.rooms:
		if room.is_demolishing():
			gone.append(room.id)
	var from := Vector3i(gate.origin.x, gate.origin.y, gate.level)
	var today: Dictionary[StringName, bool] = reachable_rooms(base, from, defs, gone)
	for room: RoomState in removing:
		gone.append(room.id)
	var after: Dictionary[StringName, bool] = reachable_rooms(base, from, defs, gone)
	for room: RoomState in base.rooms:
		if room.id in gone or HALLS.has(room.def_id):
			continue
		if today.has(room.id) and not after.has(room.id):
			return true
	return false


static func _search(
	base: BaseState, from: Vector3i, to: Vector3i, defs: Dictionary, ignore_doors: bool
) -> Array[Vector3i]:
	var cells: Dictionary[Vector3i, RoomState] = occupancy(base, defs)
	var gates: Dictionary[Vector4i, bool] = room_door_edges(base, defs)
	var blocked: Dictionary[Vector3i, bool] = {}
	if not ignore_doors:
		blocked = sealed_cells(base)
	if not cells.has(from) or not cells.has(to) or blocked.has(to):
		return []
	var came: Dictionary[Vector3i, Vector3i] = {from: from}
	var frontier: Array[Vector3i] = [from]
	var head: int = 0
	while head < frontier.size():
		var cell: Vector3i = frontier[head]
		head += 1
		if cell == to:
			return _trace(came, from, to)
		for next: Vector3i in _neighbours(cells, cell, gates, ignore_doors):
			if not came.has(next) and not blocked.has(next):
				came[next] = cell
				frontier.append(next)
	return []


## The room doors of [param base] as Vector4i(room cell x, y, level, side) -> true when the
## door blocks (a sealed, built BLAST door). Not cached: doors change without a room revision.
static func room_door_edges(base: BaseState, _defs: Dictionary) -> Dictionary[Vector4i, bool]:
	var edges: Dictionary[Vector4i, bool] = {}
	for room: RoomState in base.rooms:
		for door: RoomDoorState in room.doors:
			edges[Vector4i(door.cell.x, door.cell.y, room.level, door.side)] = door.blocks()
	return edges


static func _neighbours(
	cells: Dictionary[Vector3i, RoomState],
	cell: Vector3i,
	gates: Dictionary[Vector4i, bool],
	ignore_doors: bool
) -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	var room: RoomState = cells[cell]
	for side: int in _STEPS.size():
		var step: Vector2i = _STEPS[side]
		var next := Vector3i(cell.x + step.x, cell.y + step.y, cell.z)
		var other: RoomState = cells.get(next)
		if other == null:
			continue
		if other == room or (HALLS.has(room.def_id) and HALLS.has(other.def_id)):
			found.append(next)
		elif HALLS.has(room.def_id) or HALLS.has(other.def_id):
			if _door_open(gates, cell, side, room, ignore_doors):
				found.append(next)
	if SHAFTS.has(room.def_id):
		for dz: int in [-1, 1]:
			var next := Vector3i(cell.x, cell.y, cell.z + dz)
			var other: RoomState = cells.get(next)
			if other != null and SHAFTS.has(other.def_id):
				found.append(next)
	return found


## True when the step from [param cell] by [param side] between a room and a hall goes through
## a door that lets it pass; [param room] is the room on [param cell].
static func _door_open(
	gates: Dictionary[Vector4i, bool],
	cell: Vector3i,
	side: int,
	room: RoomState,
	ignore_doors: bool
) -> bool:
	var key := Vector4i(cell.x, cell.y, cell.z, side)
	if HALLS.has(room.def_id):
		# From the hall into the room: the door is on the room cell, looking back.
		var step: Vector2i = _STEPS[side]
		key = Vector4i(cell.x + step.x, cell.y + step.y, cell.z, side ^ 1)
	if not gates.has(key):
		return false
	return ignore_doors or not gates[key]


## The room-door key of the step [param from] to [param to] (adjacent cells): the room cell and
## the side its door would be on, or NO_EDGE when the step is not between a room and a hall.
static func _edge_key(
	cells: Dictionary[Vector3i, RoomState], from: Vector3i, to: Vector3i
) -> Vector4i:
	var room: RoomState = cells.get(from)
	var other: RoomState = cells.get(to)
	if room == null or other == null or room == other or from.z != to.z:
		return NO_EDGE
	if HALLS.has(room.def_id) == HALLS.has(other.def_id):
		return NO_EDGE
	var side: int = _STEPS.find(Vector2i(to.x - from.x, to.y - from.y))
	if side < 0:
		return NO_EDGE
	if HALLS.has(room.def_id):
		return Vector4i(to.x, to.y, to.z, side ^ 1)
	return Vector4i(from.x, from.y, from.z, side)


static func _trace(
	came: Dictionary[Vector3i, Vector3i], from: Vector3i, to: Vector3i
) -> Array[Vector3i]:
	var cells: Array[Vector3i] = [to]
	var cell: Vector3i = to
	while cell != from:
		cell = came[cell]
		cells.append(cell)
	cells.reverse()
	return cells
