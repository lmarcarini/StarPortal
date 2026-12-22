class_name BaseArtefacts3D
extends Node3D
## The artefacts in the base's 3D cut-away (owner, 2026-12-22): each stands on its hover pallet in
## the Gate Room or in its storage room, and glides through the halls, doors and lifts to the
## next one when it is moved. An artefact without a model of its own rides as a crate and, once
## in a storage room, is the crate BaseDressing3D puts on the shelf ([method crates]). A move
## waits until the Base is looked at ([PalletTrip]). Presentation only: the state has the
## artefact in its new place from the start.
## Bible: docs/content/m4-core-systems.md section 5 (The hover pallet); base-3d.md section 3

## Scale of a pallet and its load, so that the Spine passes under the picture of a door.
const SCALE: float = 0.6
## A glide lasts at most about this long, however far the rooms are, in seconds.
const LONGEST: float = 14.0
## Where artefacts stand in the Gate Room: cells of the room, two in holding, then those waiting.
const GATE_CELLS: Array[Vector2i] = [Vector2i(2, 6), Vector2i(5, 6), Vector2i(3, 7)]
const _GATE_ROOM: StringName = &"room_gate"


## A place where an artefact stands: a world point on the floor, and its cell with the level.
class Spot:
	extends RefCounted
	var at: Vector3
	var cell: Vector3i


var _level: int = 1
var _artefacts: ArtefactsState = null
var _trips: Dictionary[int, PalletTrip] = {}
## Per artefact, the place (see spot_of) it stands at or is going to, and the level of each
## point of its path.
var _places: Dictionary[int, Vector2i] = {}
var _levels: Dictionary[int, PackedInt32Array] = {}


## Shows the artefacts of level [param level].
func show_level(level: int) -> void:
	_level = level
	for uid: int in _trips:
		_trips[uid].pallet.visible = level_of(uid) == _level


## The trip of artefact [param uid], or null when it is not drawn here.
func trip_of(uid: int) -> PalletTrip:
	return _trips.get(uid)


## The level artefact [param uid] is seen on now.
func level_of(uid: int) -> int:
	var levels: PackedInt32Array = _levels[uid]
	var trip: PalletTrip = _trips[uid]
	if trip.is_waiting():
		return levels[0]
	return levels[trip.pallet.passed()] if trip.pallet.is_moving() else levels[levels.size() - 1]


## The artefacts of [param state] that stand as crates on a storage room's shelves: those
## without a model, once they have arrived.
func crates(state: GameState) -> ArtefactsState:
	var found := ArtefactsState.new()
	for record: ArtefactRecord in state.artefacts.items:
		if record.room_uid >= 0 and not _trips.has(record.uid):
			found.items.append(record)
	return found


## Follows [param state] for [param delta] seconds; [param seen] while the Base is in view.
func advance(state: GameState, delta: float, seen: bool) -> void:
	var fresh: bool = state.artefacts != _artefacts
	if fresh:
		for uid: int in _trips.keys():
			_drop(uid)
		_places.clear()
		_artefacts = state.artefacts
	for uid: int in _places.keys():
		if ArtefactRules.find(state, uid) == null:
			_drop(uid)
			_places.erase(uid)
	for record: ArtefactRecord in state.artefacts.items:
		_follow(state, record)
	var sight: PalletTrip.Sight = PalletTrip.Sight.SEEN if seen else PalletTrip.Sight.AWAY
	for uid: int in _trips.keys():
		_trips[uid].advance(delta, sight)
		_trips[uid].pallet.visible = level_of(uid) == _level
		if _trips[uid].leaving and not _trips[uid].is_busy():
			_drop(uid)


# Sends [param record]'s pallet to its place when that changed; the first time it is just there.
func _follow(state: GameState, record: ArtefactRecord) -> void:
	var known: bool = _places.has(record.uid)
	var from: Vector2i = _places.get(record.uid, Vector2i.ZERO)
	if known and from.x == record.room_uid:
		return
	_places.erase(record.uid)
	var place := Vector2i(record.room_uid, _free_slot(record.room_uid))
	var to: Spot = spot_of(state, place)
	_places[record.uid] = place
	if to == null:
		_drop(record.uid)
		return
	var def: ArtefactDef = state.artefact_defs.get(record.artefact)
	var shelved: bool = place.x >= 0 and (def == null or def.model == null)
	var start: Spot = spot_of(state, from) if known else null
	if start == null:
		_drop(record.uid)
		if not shelved:
			_stand(record.uid, def, to)
		return
	if not _trips.has(record.uid):
		_stand(record.uid, def, start)
	_trips[record.uid].leaving = shelved
	_send(state, record.uid, start, to)


func _stand(uid: int, def: ArtefactDef, spot: Spot) -> void:
	var trip := PalletTrip.new()
	trip.uid = uid
	trip.pallet = HoverPallet.new()
	trip.pallet.scale = Vector3.ONE * SCALE
	trip.pallet.carry(def)
	add_child(trip.pallet)
	trip.pallet.put(spot.at)
	_levels[uid] = PackedInt32Array([spot.cell.z])
	_trips[uid] = trip


# Orders the glide from spot [param from] to spot [param to] through the base's doors and lifts;
# with no way between them, it is just there.
func _send(state: GameState, uid: int, from: Spot, to: Spot) -> void:
	var trip: PalletTrip = _trips[uid]
	var steps: PackedVector3Array = BasePaths.find(
		state.base, from.cell, to.cell, state.room_defs, true
	)
	if steps.is_empty():
		trip.order(PackedVector3Array())
		trip.pallet.put(to.at)
		_levels[uid] = PackedInt32Array([to.cell.z])
		return
	var path := PackedVector3Array([from.at])
	var levels := PackedInt32Array([from.cell.z])
	for step: Vector3 in steps.slice(1, -1):
		path.append(PlanPicker.to_world(Vector2(step.x, step.y)))
		levels.append(int(step.z))
	path.append(to.at)
	levels.append(to.cell.z)
	_levels[uid] = levels
	trip.order(path, 0.0, maxf(HoverPallet.SPEED, HoverPallet.length_of(path) / LONGEST))


func _drop(uid: int) -> void:
	if _trips.has(uid):
		_trips[uid].pallet.queue_free()
	_trips.erase(uid)
	_levels.erase(uid)


# The lowest slot nobody stands in at [param room_uid] (or IN_HOLDING, AT_GATE...).
func _free_slot(room_uid: int) -> int:
	var slot: int = 0
	while _places.values().has(Vector2i(room_uid, slot)):
		slot += 1
	return slot


## The spot of [param place] (x: a room uid, IN_HOLDING or AT_GATE; y: the slot there) in
## [param state]'s base, or null when there is none.
static func spot_of(state: GameState, place: Vector2i) -> Spot:
	var room: RoomState = null
	var cell := Vector2i.ZERO
	if place.x >= 0:
		room = state.base.find_room(ModifierRules.room_id_of(place.x))
	elif place.x != ArtefactRecord.CARRIED:
		for other: RoomState in state.base.rooms:
			room = other if other.def_id == _GATE_ROOM else room
		var spot: int = place.y + (2 if place.x == ArtefactRecord.AT_GATE else 0)
		if spot >= GATE_CELLS.size():
			return null
		cell = GATE_CELLS[spot]
	var def: RoomDef = null if room == null else state.room_defs.get(room.def_id)
	if def == null or not room.is_built():
		return null
	if place.x >= 0:
		cell = Vector2i(1 + place.y, def.size_cells.y / 2)
	var found := Spot.new()
	found.at = DressingRules.to_world(room, def, cell, Vector2.ZERO)
	var floor_cell: Vector2i = DressingRules.world_cell(room, found.at)
	found.cell = Vector3i(floor_cell.x, floor_cell.y, room.level)
	return found
