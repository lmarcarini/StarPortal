class_name HallArtefacts
extends Node3D
## The artefacts kept in the Gate Room, standing in the 3D hall on their hover pallets (owner,
## 2026-12-22). One brought home comes out of the open horizon behind the team, glides down the
## ramp and settles on a free spot; one moved to a storage room glides out of the hall, and back
## in when it returns. The Spine's discs follow the Ring ([SpineDiscs]). A loaded game finds
## them in place. Presentation only: the artefact is where the state says from the start.
## Bible: docs/content/m4-core-systems.md section 5 (The hover pallet)

## Screens that cover the hall join this group: no artefact moves behind them.
const COVER_GROUP: StringName = &"hall_cover"
## Where the artefacts stand: two in holding, then one waiting at the gate. More are not drawn.
## The right one is last: it stands in front of the drone station.
const SPOTS: Array[Vector3] = [Vector3(-6.4, 0, 5.2), Vector3(-9.3, 0, 6.6), Vector3(6.0, 0, 5.2)]
## Where they leave the picture and come in: past the left edge, in front of the stairs.
const EXIT: Vector3 = Vector3(-14.5, 0, 6.6)
## Seconds the pallet lets the team walk ahead.
const TEAM_GAP: float = 7.0
## Clear floor in front of the ramp's rails, and how far behind the horizon the glide starts.
const _RAMP_CLEAR: float = 1.5
const _BEHIND: float = 1.3

var _station: StationScene = null
var _view: Station3D = null
var _artefacts: ArtefactsState = null
var _trips: Array[PalletTrip] = []
var _discs: Dictionary[int, SpineDiscs] = {}
var _through: Dictionary[int, bool] = {}
var _ring: RingLayer = null


## Adds the artefacts to [param station]'s 3D hall [param view].
static func install(station: StationScene, view: Station3D) -> HallArtefacts:
	var hall := HallArtefacts.new()
	hall.name = "HallArtefacts"
	hall._station = station
	hall._view = view
	view.get_root().add_child(hall)
	return hall


## The trip of artefact [param uid] (its pallet and place), or null when it is not in the hall.
func trip_of(uid: int) -> PalletTrip:
	for trip: PalletTrip in _trips:
		if trip.uid == uid:
			return trip
	return null


## The Spine's discs of artefact [param uid], or null.
func discs_of(uid: int) -> SpineDiscs:
	return _discs.get(uid)


func _process(delta: float) -> void:
	if SimClock.simulation != null:
		advance(SimClock.simulation.state, delta, _sight())


## Follows [param state] for [param delta] seconds, with the player's [param sight] of the hall.
func advance(state: GameState, delta: float, sight: PalletTrip.Sight) -> void:
	var fresh: bool = state.artefacts != _artefacts
	if fresh:
		_clear()
		_artefacts = state.artefacts
	var here: Array[int] = ArtefactRules.holding(state) + ArtefactRules.at_gate(state)
	for uid: int in here:
		_receive(state, uid, fresh)
	for trip: PalletTrip in _trips.duplicate():
		if not trip.uid in here:
			_dismiss(state, trip)
		_pass_ring(trip)
		trip.advance(delta, sight)
		if trip.leaving and not trip.is_busy():
			_drop(trip)
	_turn_discs(state, delta)


# Stands artefact [param uid] in the hall, at once in a [param fresh] hall; else on its way in.
func _receive(state: GameState, uid: int, fresh: bool) -> void:
	var trip: PalletTrip = trip_of(uid)
	if trip != null:
		if trip.leaving:
			trip.leaving = false
			trip.order(_from_exit(trip.place))
		return
	var spot: int = _free_spot()
	if spot < 0:
		return
	trip = PalletTrip.new()
	trip.uid = uid
	trip.place = spot
	trip.pallet = HoverPallet.new()
	var record: ArtefactRecord = ArtefactRules.find(state, uid)
	var def: ArtefactDef = state.artefact_defs.get(record.artefact)
	trip.pallet.carry(def)
	add_child(trip.pallet)
	_trips.append(trip)
	_discs[uid] = SpineDiscs.of(trip.pallet.load_model)
	if fresh:
		trip.pallet.put(SPOTS[spot])
		return
	var is_new: bool = record.state == ArtefactRecord.ArtefactState.RECOVERED
	_through[uid] = is_new and _is_open()
	trip.order_in(_way_in(spot) if _through[uid] else _from_exit(spot), TEAM_GAP if is_new else 0.0)


# Sends [param trip] out of the hall, or takes it away at once when intruders carry it or it is
# no longer the player's.
func _dismiss(state: GameState, trip: PalletTrip) -> void:
	if trip.leaving:
		return
	trip.leaving = true
	var record: ArtefactRecord = ArtefactRules.find(state, trip.uid)
	var is_lost: bool = record == null or record.room_uid == ArtefactRecord.CARRIED
	if is_lost or not trip.pallet.visible:
		_drop(trip)
	else:
		trip.order(_way_out(trip.place))


# Out of the horizon, down the ramp, clear of its rails and to [param spot].
func _way_in(spot: int) -> PackedVector3Array:
	var ramp: PackedVector3Array = FloorPaths3D.path_of(_view, Actor.Route.RAMP_DOWN, &"")
	var start: Vector3 = ramp[1] - Vector3(0, 0, _BEHIND + ramp[1].z)
	var foot: Vector3 = ramp[2]
	return PackedVector3Array(
		[start, ramp[1], foot, foot + Vector3(0, 0, _RAMP_CLEAR), SPOTS[spot]]
	)


# From [param spot] past the left edge; from the right, round the foot of the ramp.
func _way_out(spot: int) -> PackedVector3Array:
	var path := PackedVector3Array([SPOTS[spot]])
	if SPOTS[spot].x > 0.0:
		var foot: Vector3 = FloorPaths3D.path_of(_view, Actor.Route.RAMP_DOWN, &"")[2]
		for x: float in [2.6, -2.6]:
			path.append(Vector3(x, 0, foot.z + _RAMP_CLEAR))
	path.append(EXIT)
	return path


# The way in from the left edge to [param spot].
func _from_exit(spot: int) -> PackedVector3Array:
	var path: PackedVector3Array = _way_out(spot)
	path.reverse()
	return path


# Ripples the horizon as [param trip]'s pallet comes through it. One that waited until the
# wormhole had closed is already through: it glides on from the foot of the ramp.
func _pass_ring(trip: PalletTrip) -> void:
	if not _through.get(trip.uid, false):
		return
	if trip.is_waiting():
		if not _is_open():
			_through[trip.uid] = false
			trip.order_in(_way_in(trip.place).slice(2))
		return
	var ring: RingLayer = _ring_layer()
	if not is_instance_valid(ring.ring_3d):
		_through[trip.uid] = false
	elif trip.pallet.global_position.z >= ring.ring_3d.global_position.z:
		_through[trip.uid] = false
		ring.ring_3d.ripple_at(trip.pallet.global_position + Vector3(0, 1.2, 0))


func _turn_discs(state: GameState, delta: float) -> void:
	var ring: RingLayer = _ring_layer()
	if ring == null:
		return
	var motion: bool = Settings.get_bool(&"display", &"ambient_movement")
	for discs: SpineDiscs in _discs.values():
		if discs != null:
			discs.advance(delta, ring.look, state.gate.current_address, motion)


func _free_spot() -> int:
	for spot: int in SPOTS.size():
		if not _trips.any(func(trip: PalletTrip) -> bool: return trip.place == spot):
			return spot
	return -1


func _drop(trip: PalletTrip) -> void:
	_trips.erase(trip)
	_discs.erase(trip.uid)
	_through.erase(trip.uid)
	trip.pallet.queue_free()


func _clear() -> void:
	for trip: PalletTrip in _trips.duplicate():
		_drop(trip)


func _is_open() -> bool:
	var ring: RingLayer = _ring_layer()
	return ring != null and ring.look.phase == RingLook.Phase.OPEN


func _sight() -> PalletTrip.Sight:
	if not _station.is_visible_in_tree():
		return PalletTrip.Sight.AWAY
	for cover: Node in get_tree().get_nodes_in_group(COVER_GROUP):
		if cover is CanvasItem and (cover as CanvasItem).is_visible_in_tree():
			return PalletTrip.Sight.COVERED
	return PalletTrip.Sight.SEEN


func _ring_layer() -> RingLayer:
	if not is_instance_valid(_ring):
		_ring = _station.find_child("RingLayer", true, false) as RingLayer
	return _ring
