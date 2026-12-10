class_name AddonSlots
extends RefCounted
## Addon slots of a room, pure (owner playtest 2026-12-10): a room holds as many slot-using
## installations as its size allows: 1 for up to 6 cells, 2 for up to 12, 3 above. Corridors,
## lifts and stairs have none. Installations with uses_slot false (the Shutter, the Drone bay
## and the drone modules) and door installations take no slot. A room already over its count
## (an older save) keeps what it has; only new installs are refused.
## Bible: docs/content/m4c-incursions.md section 6

## Largest room footprint (in cells) with 1 slot, and with 2.
const ONE_SLOT_MAX_CELLS: int = 6
const TWO_SLOTS_MAX_CELLS: int = 12


## The slot count of a room of [param def].
static func count(def: RoomDef) -> int:
	if def == null or BasePaths.HALLS.has(def.id):
		return 0
	var cells: int = def.size_cells.x * def.size_cells.y
	if cells <= ONE_SLOT_MAX_CELLS:
		return 1
	if cells <= TWO_SLOTS_MAX_CELLS:
		return 2
	return 3


## The installations of [param room] that take a slot, in fitting order.
static func used(state: GameState, room: RoomState) -> Array[InstallationState]:
	var found: Array[InstallationState] = []
	for item: InstallationState in room.installations:
		var def: InstallationDef = state.installation_defs.get(item.def)
		if def == null or def.uses_slot:
			found.append(item)
	return found


## True when [param room] has a free slot for another slot-using installation.
static func has_free(state: GameState, room: RoomState) -> bool:
	return used(state, room).size() < count_of(state, room)


## The slot count of [param room] of [param state].
static func count_of(state: GameState, room: RoomState) -> int:
	var def: RoomDef = state.room_defs.get(room.def_id)
	return count(def)
