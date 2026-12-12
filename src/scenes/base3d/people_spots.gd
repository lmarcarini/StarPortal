class_name PeopleSpots
extends RefCounted
## Where the people of the base stand still in the 3D view (M16-13), decided once a tick from the
## simulation's state: a person at work in their assigned room stands on one of the room's work
## spots (the dressing's, else a grid over the room's floor), facing the way the spot does; a
## person resting in Quarters stands on a grid over its floor; two people chatting in a corridor
## face each other. Everyone else who is in a room (or a hall) has no fixed place and stands
## where the simulation put them. The spot of a worker is their rank among the people assigned to
## the room, by id, so it never changes when somebody takes a break. Pure.
## Design: docs/content/base-3d.md section 4

## Pose names of StaffSprite3D (BodyFrames).
const WORK: String = "work"
const IDLE: String = "idle"
## Working seated at a desk (a spot marked "seated"), sitting on a bunk or bench at rest, and
## resting on the floor when the rest spots are full.
const SIT_WORK: String = "sit_work"
const REST: String = "rest"
const SIT: String = "sit"


## The standing place of one person.
class Stand:
	extends RefCounted
	## True when [member position] is where to stand; false: stand where the simulation says.
	var fixed: bool = false
	## The floor point, in the world.
	var position: Vector3 = Vector3.ZERO
	## The direction faced (a world vector), or zero to keep the way last faced.
	var face: Vector3 = Vector3.ZERO
	## "work", "sit_work", "rest" or "idle".
	var pose: String = IDLE
	## Who this person chats with, or &"".
	var partner: StringName = &""


## The stands of every placed person at a room (not walking, not away) of [param state].
## [param spots_of] takes a RoomState and returns its work spots as BaseDressing3D.work_spots();
## [param rests_of] (optional) its rest spots as BaseDressing3D.rest_spots().
static func compute(
	state: GameState, spots_of: Callable, rests_of: Callable = Callable()
) -> Dictionary[StringName, Stand]:
	var out: Dictionary[StringName, Stand] = {}
	var assigned: Dictionary[StringName, Array] = {}
	var resting: Dictionary[StringName, Array] = {}
	var chatters: Dictionary[Vector3i, Array] = {}
	for person: PersonState in state.staff.people:
		if person.is_assigned():
			_add(assigned, person.room_id, person.id)
		if not person.has_position() or person.walk_state != PersonState.WalkState.AT_ROOM:
			continue
		var stand := Stand.new()
		out[person.id] = stand
		_classify(state, person, stand, resting, chatters)
	_place_workers(state, out, assigned, spots_of)
	_place_resters(state, out, resting, rests_of)
	_pair_chatters(out, chatters)
	return out


# Fills [param stand] with the person's pose, and files them under the room they work or rest in.
static func _classify(
	state: GameState,
	person: PersonState,
	stand: Stand,
	resting: Dictionary[StringName, Array],
	chatters: Dictionary[Vector3i, Array]
) -> void:
	var room: RoomState = ShiftRules.room_at(state, person)
	if room == null or ShiftRules.is_hall(room) or ShiftRules.on_break(person):
		if ShiftRules.chatting(state, person):
			_add_cell(chatters, person.pos(), person.id)
		return
	var rests: bool = ShiftRules.resting(state, person)
	if room.id == person.room_id and not rests:
		stand.fixed = true
		stand.pose = WORK
	elif rests and room.def_id == WalkRules.QUARTERS_DEF:
		stand.fixed = true
		_add(resting, room.id, person.id)


static func _place_workers(
	state: GameState,
	out: Dictionary[StringName, Stand],
	assigned: Dictionary[StringName, Array],
	spots_of: Callable
) -> void:
	for room_id: StringName in assigned:
		var room: RoomState = state.base.find_room(room_id)
		if room == null:
			continue
		var members: Array = assigned[room_id]
		members.sort()
		var spots: Array[Dictionary] = spots_of.call(room)
		if spots.is_empty():
			spots = grid(state, room, members.size(), StaffRules.slots(state, room))
		for rank: int in members.size():
			var stand: Stand = out.get(members[rank])
			if stand == null or not stand.fixed or stand.pose != WORK:
				continue
			var spot: Dictionary = spots[rank % spots.size()]
			stand.position = spot["position"]
			if spot.get("seated", false):
				stand.pose = SIT_WORK
			var yaw: float = spot["yaw"]
			stand.face = _facing(yaw)


# Resters take the room's rest spots in rank order, sitting; the rest sit on the floor on a grid.
static func _place_resters(
	state: GameState,
	out: Dictionary[StringName, Stand],
	resting: Dictionary[StringName, Array],
	rests_of: Callable
) -> void:
	for room_id: StringName in resting:
		var members: Array = resting[room_id]
		members.sort()
		var room: RoomState = state.base.find_room(room_id)
		var seats: Array[Dictionary] = []
		if rests_of.is_valid():
			seats = rests_of.call(room)
		var spots: Array[Dictionary] = grid(state, room, members.size())
		for rank: int in members.size():
			var stand: Stand = out[members[rank]]
			if rank < seats.size():
				stand.position = seats[rank]["position"]
				var yaw: float = seats[rank]["yaw"]
				stand.face = _facing(yaw)
				stand.pose = SIT
				continue
			stand.position = spots[rank % spots.size()]["position"]
			stand.face = _facing(0.0)
			stand.pose = REST


static func _pair_chatters(
	out: Dictionary[StringName, Stand], chatters: Dictionary[Vector3i, Array]
) -> void:
	for cell: Vector3i in chatters:
		var ids: Array = chatters[cell]
		ids.sort()
		for i: int in ids.size():
			out[ids[i]].partner = ids[(i + 1) % ids.size()]


## [param count] (at least [param slots]) spots in a grid over the floor of [param room], as
## BaseDressing3D.work_spots() lists them, facing south; empty for a room without a def.
static func grid(
	state: GameState, room: RoomState, count: int, slots: int = 0
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var def: RoomDef = state.room_defs.get(room.def_id)
	if def == null:
		return [{"position": BaseKit.cell_center(room.origin), "yaw": 0.0}]
	var area: Rect2i = BaseRules.footprint(room, def)
	for frac: Vector2 in RoomSpots.for_room(def, area.size, maxi(count, slots)):
		var at: Vector2 = Vector2(area.position) + Vector2(area.size) * frac
		out.append({"position": PlanPicker.to_world(at), "yaw": 0.0})
	return out


static func _facing(yaw: float) -> Vector3:
	return Vector3(sin(yaw), 0.0, cos(yaw))


static func _add(into: Dictionary[StringName, Array], key: StringName, id: StringName) -> void:
	if not into.has(key):
		into[key] = []
	into[key].append(id)


static func _add_cell(into: Dictionary[Vector3i, Array], key: Vector3i, id: StringName) -> void:
	if not into.has(key):
		into[key] = []
	into[key].append(id)
