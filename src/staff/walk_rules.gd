class_name WalkRules
extends RefCounted
## Pure rules of people walking on the base (M16-04, docs/content/base-3d.md section 6): who is
## away, where a person appears or is placed, where they are headed, and how fast they walk.
## Fixed rules, so results are deterministic: a room's "first cell" is the top-left cell of its
## footprint; the base entrance is the first built lift or stairs on Level 1 in base order (its
## first cell), else the first door cell of the Control Room (its first cell when it has no
## door); a person without a position goes to their assigned room, else the first built Quarters,
## else the Control Room.
## Bible: docs/content/base-3d.md sections 6 and 9, docs/content/m4c-incursions.md section 3

const QUARTERS_DEF: StringName = &"room_quarters"
const CORRIDOR_DEF: StringName = &"room_corridor"
const CONTROL_DEF: StringName = &"room_control"
const GATE_DEF: StringName = &"room_gate"
## Ticks a person with no path waits before trying again (one hour).
const RETRY_TICKS: int = 60
## No cell, as returned when the base has nowhere to put someone.
const NO_CELL: Vector3i = Vector3i(-1, -1, PersonState.NO_LEVEL)


## True when [param person] is not on base: still arriving, or on a team through the
## Ring ([param away_ids] is state.expeditions.away_ids()).
static func is_away(state: GameState, person: PersonState, away_ids: Array[StringName]) -> bool:
	return not person.is_on_base(state.clock.tick) or person.id in away_ids


## The top-left cell (x, y, level) of [param room], or NO_CELL when its def is unknown.
static func first_cell(state: GameState, room: RoomState) -> Vector3i:
	var def: RoomDef = state.room_defs.get(room.def_id)
	if def == null:
		return NO_CELL
	var area: Rect2i = BaseRules.footprint(room, def)
	return Vector3i(area.position.x, area.position.y, room.level)


## The first built room of [param def_id] in base order, or null.
static func first_room(state: GameState, def_id: StringName) -> RoomState:
	for room: RoomState in state.base.rooms:
		if room.def_id == def_id and room.is_built():
			return room
	return null


## Where hires appear: see the class doc. NO_CELL when the base has neither.
static func entrance(state: GameState) -> Vector3i:
	for room: RoomState in state.base.rooms:
		if room.level == 1 and room.is_built() and room.def_id in BasePaths.SHAFTS:
			return first_cell(state, room)
	var control: RoomState = first_room(state, CONTROL_DEF)
	if control == null:
		return NO_CELL
	if not control.doors.is_empty():
		var door: RoomDoorState = control.doors[0]
		return Vector3i(door.cell.x, door.cell.y, control.level)
	return first_cell(state, control)


## Where someone back from the Ring appears: the Gate Room's first cell, else the entrance.
static func return_cell(state: GameState) -> Vector3i:
	var gate: RoomState = first_room(state, GATE_DEF)
	return entrance(state) if gate == null else first_cell(state, gate)


## Where a person with no position stands: their room, else a Quarters, else the Control Room.
static func default_cell(state: GameState, person: PersonState) -> Vector3i:
	var room: RoomState = state.base.find_room(person.room_id)
	if room == null or not room.is_built():
		room = first_room(state, QUARTERS_DEF)
	if room == null:
		room = first_room(state, CONTROL_DEF)
	return NO_CELL if room == null else first_cell(state, room)


## Cells a tick for [param person]: the squads' (balance), half of it, at least 1, when injured.
static func cells_per_tick(state: GameState, person: PersonState) -> int:
	var cells: int = state.balance.squad_cells_per_tick
	return maxi(1, cells / 2) if person.is_injured() else cells


## Step cost of changing level: squad_level_ticks ticks' worth of the person's speed.
static func level_cost(state: GameState, person: PersonState) -> int:
	return state.balance.squad_level_ticks * cells_per_tick(state, person)


## The built Quarters nearest [param from] by walking distance (ties: base order), as its first
## cell; NO_CELL when none can be reached.
static func nearest_quarters(state: GameState, from: Vector3i) -> Vector3i:
	var best: Vector3i = NO_CELL
	var best_steps: int = -1
	for room: RoomState in state.base.rooms:
		if room.def_id != QUARTERS_DEF or not room.is_built():
			continue
		var target: Vector3i = first_cell(state, room)
		var steps: int = BasePaths.walking_distance(state.base, from, target, state.room_defs)
		if steps >= 0 and (best_steps < 0 or steps < best_steps):
			best = target
			best_steps = steps
	return best


## A number that changes whenever paths may have changed: the room revision, the room count,
## and every door's blocking state (doors change without a room revision).
static func base_key(state: GameState) -> int:
	var parts: PackedInt64Array = [RoomState.revision, state.base.rooms.size()]
	for room: RoomState in state.base.rooms:
		if room.doors.is_empty():
			continue
		for door: RoomDoorState in room.doors:
			parts.append(int(door.blocks()))
	for door: DoorState in state.base.doors:
		parts.append(door.mode)
	return hash(parts)
