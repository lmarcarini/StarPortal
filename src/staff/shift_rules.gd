class_name ShiftRules
extends RefCounted
## Pure rules of shifts, rest and drifting on the base (M16-06): who is on shift at an hour, who
## should rest, which Quarters has a free bed, who may take a break and where, and who is
## chatting. Moved from the plan's AmbientRules; the simulation's WalkSystem uses them with its
## own `walk` random stream. Nothing here changes state or rolls dice.
## Shift rule: by day (06:00 to 22:00) everyone works; at night one person in
## NIGHT_SHIFT_SHARE stays on shift, chosen by a fixed rule from their id. The old rule used
## String.hash(), which Godot does not promise to keep across versions, so the id is hashed by
## 32-bit FNV-1a over its UTF-8 bytes: stable, but it picks different people than before.
## Bible: docs/content/base-3d.md section 7

## Night runs from this hour to MORNING_HOUR.
const NIGHT_HOUR: int = 22
const MORNING_HOUR: int = 6
## One person in NIGHT_SHIFT_SHARE stays on shift at night.
const NIGHT_SHIFT_SHARE: int = 4
## Ticks in an hour; breaks are rolled once an hour.
const HOUR_TICKS: int = 60
const _FNV_OFFSET: int = 0x811c9dc5
const _FNV_PRIME: int = 0x01000193
const _MASK_32: int = 0xffffffff


## The hour of the day (0 to 23) at the clock's current tick.
static func hour_of(state: GameState) -> int:
	# Campaigns start at midnight, so no calendar date is needed (asked for everyone, every tick).
	@warning_ignore("integer_division")
	return state.clock.tick % TimeMath.TICKS_PER_DAY / HOUR_TICKS


## True when [param hour] is at night.
static func is_night(hour: int) -> bool:
	return hour >= NIGHT_HOUR or hour < MORNING_HOUR


## A stable number from [param person_id] (32-bit FNV-1a over its UTF-8 bytes).
static func id_hash(person_id: StringName) -> int:
	var value: int = _FNV_OFFSET
	for byte: int in String(person_id).to_utf8_buffer():
		value = ((value ^ byte) * _FNV_PRIME) & _MASK_32
	return value


## True when [param person_id] works at [param hour]: everyone by day, one in four at night.
static func on_shift(person_id: StringName, hour: int) -> bool:
	if not is_night(hour):
		return true
	return id_hash(person_id) % NIGHT_SHIFT_SHARE == 0


## True when [param person] should be resting now: unassigned, or off shift at night.
static func resting(state: GameState, person: PersonState) -> bool:
	return not person.is_assigned() or not on_shift(person.id, hour_of(state))


## True when [param person] is resting or on the way to rest now, wherever that is: in a bed, or
## where they stand when no bed is free (WalkSystem sets the purpose).
static func is_at_rest(person: PersonState) -> bool:
	if not person.has_position() or person.walk_state == PersonState.WalkState.AWAY:
		return false
	return person.purpose == PersonState.Purpose.REST


## True when the clock is on the hour, when each worker rolls for a break.
static func is_roll_tick(state: GameState) -> bool:
	return state.clock.tick % HOUR_TICKS == 0


## The room [param person] stands in, or null.
static func room_at(state: GameState, person: PersonState) -> RoomState:
	if not person.has_position():
		return null
	return BasePaths.occupancy(state.base, state.room_defs).get(person.pos())


## True when [param room] is a hall (corridor, lift or stairs).
static func is_hall(room: RoomState) -> bool:
	return room != null and BasePaths.HALLS.has(room.def_id)


## True when [param person] is on a break (drifting) on base.
static func on_break(person: PersonState) -> bool:
	return (
		person.purpose == PersonState.Purpose.DRIFT
		and person.walk_state != PersonState.WalkState.AWAY
	)


## Beds taken in Quarters [param room] by people other than [param person]: those resting there
## (in it and not assigned to it or on a break) and those walking to it to rest.
static func beds_taken(state: GameState, room: RoomState, person: PersonState) -> int:
	var taken: int = 0
	var cells: Dictionary[Vector3i, RoomState] = BasePaths.occupancy(state.base, state.room_defs)
	for other: PersonState in state.staff.people:
		if other == person or not other.has_position():
			continue
		if other.walk_state == PersonState.WalkState.WALKING:
			if other.purpose == PersonState.Purpose.REST and cells.get(other.dest_pos()) == room:
				taken += 1
		elif other.walk_state == PersonState.WalkState.AT_ROOM:
			var here: bool = cells.get(other.pos()) == room
			if here and other.room_id != room.id and not on_break(other):
				taken += 1
	return taken


## Where [param person] rests: the bed they are already walking to, else the first cell of the
## Quarters with a free bed nearest them (by walking distance, ties in base order), else their own
## cell (no Quarters, or none with a free bed or a way in).
static func bed_cell(state: GameState, person: PersonState) -> Vector3i:
	var best: Vector3i = person.pos()
	var best_steps: int = -1
	var cells: Dictionary[Vector3i, RoomState] = BasePaths.occupancy(state.base, state.room_defs)
	var kept: RoomState = cells.get(person.dest_pos())
	var walking: bool = person.walk_state == PersonState.WalkState.WALKING
	if walking and person.purpose == PersonState.Purpose.REST and _is_quarters(kept):
		return person.dest_pos()
	for room: RoomState in RoomIndex.of_def(state.base, WalkRules.QUARTERS_DEF):
		if not room.is_built():
			continue
		if beds_taken(state, room, person) >= _beds(state, room):
			continue
		var target: Vector3i = WalkRules.first_cell(state, room)
		var steps: int = BasePaths.walking_distance(
			state.base, person.pos(), target, state.room_defs
		)
		if steps >= 0 and (best_steps < 0 or steps < best_steps):
			best = target
			best_steps = steps
	return best


## True when [param person], working in a room by day, may take a break now: they stand in their
## built room, are not resting, walking or on a break, and another worker of that room is
## present (so a room never loses its last worker present).
static func may_break(state: GameState, person: PersonState) -> bool:
	if person.walk_state != PersonState.WalkState.AT_ROOM or on_break(person):
		return false
	if is_night(hour_of(state)) or not person.is_assigned():
		return false
	var room: RoomState = room_at(state, person)
	if room == null or room.id != person.room_id:
		return false
	for other: PersonState in state.staff.people:
		if other != person and other.room_id == room.id and _present(state, other, room):
			return true
	return false


## The cells a break from [param person]'s room may go to: the first cell of every other built
## non-hall room, a corridor cell where another person on a break stands, and the "hangout"
## (the first corridor cell on the person's level, else on any level), in that order.
static func break_targets(state: GameState, person: PersonState) -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	for room: RoomState in state.base.rooms:
		if room.is_built() and not BasePaths.HALLS.has(room.def_id) and room.id != person.room_id:
			found.append(WalkRules.first_cell(state, room))
	for other: PersonState in state.staff.people:
		var at: Vector3i = (
			other.dest_pos() if other.walk_state == PersonState.WalkState.WALKING else other.pos()
		)
		var hall: bool = other != person and on_break(other) and other.has_position()
		if hall and is_hall(room_at_cell(state, at)) and not found.has(at):
			found.append(at)
	var hangout: Vector3i = _hangout(state, person.level)
	if hangout.z != PersonState.NO_LEVEL and not found.has(hangout):
		found.append(hangout)
	return found


## The room covering [param at], or null.
static func room_at_cell(state: GameState, at: Vector3i) -> RoomState:
	return BasePaths.occupancy(state.base, state.room_defs).get(at)


## True when [param person] is chatting: on a break, staying in a corridor cell (a hall) where
## another person on a break also stays. Computed, never saved; the views read it.
static func chatting(state: GameState, person: PersonState) -> bool:
	if not on_break(person) or person.walk_state != PersonState.WalkState.AT_ROOM:
		return false
	if not person.has_position() or not is_hall(room_at(state, person)):
		return false
	for other: PersonState in state.staff.people:
		var same: bool = other != person and other.has_position() and other.pos() == person.pos()
		if same and on_break(other) and other.walk_state == PersonState.WalkState.AT_ROOM:
			return true
	return false


static func _present(state: GameState, person: PersonState, room: RoomState) -> bool:
	if person.walk_state != PersonState.WalkState.AT_ROOM or on_break(person):
		return false
	return person.has_position() and room_at(state, person) == room


static func _hangout(state: GameState, level: int) -> Vector3i:
	var any: Vector3i = WalkRules.NO_CELL
	for room: RoomState in state.base.rooms:
		if room.def_id != WalkRules.CORRIDOR_DEF or not room.is_built():
			continue
		if room.level == level:
			return WalkRules.first_cell(state, room)
		if any.z == PersonState.NO_LEVEL:
			any = WalkRules.first_cell(state, room)
	return any


static func _is_quarters(room: RoomState) -> bool:
	return room != null and room.def_id == WalkRules.QUARTERS_DEF


static func _beds(state: GameState, room: RoomState) -> int:
	var def: RoomDef = state.room_defs.get(room.def_id)
	return 0 if def == null else def.beds
