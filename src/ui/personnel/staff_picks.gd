class_name StaffPicks
extends RefCounted
## The choices offered when assigning (docs/content/m26-staff-and-money.md section 6): the
## rooms a person can go to (a free slot of their role; full rooms and their own room are not
## offered), and the Unassigned people on base who can fill a room's empty slot. Read from
## StaffRules; pure, never changes the state.
## Bible: docs/content/m26-staff-and-money.md section 6


## The rooms of [param state] [param person] can be assigned to now, in base order.
static func rooms_for(state: GameState, person: PersonState) -> Array[RoomState]:
	var found: Array[RoomState] = []
	for room: RoomState in state.base.rooms:
		if room.id != person.room_id and StaffRules.slots(state, room) > 0:
			if StaffRules.assign_error(state, person.id, room.id).is_empty():
				found.append(room)
	return found


## The standing rooms of [param state] with posts for the role of [param person], other than their
## own, full or not: those with a free post first, each in base order.
static func work_rooms(state: GameState, person: PersonState) -> Array[RoomState]:
	return rooms_of_role(state, person.role).filter(
		func(room: RoomState) -> bool: return room.id != person.room_id
	)


## The standing rooms of [param state] with posts for [param role], full or not: those with a
## free post first, each in base order.
static func rooms_of_role(state: GameState, role: StringName) -> Array[RoomState]:
	var open: Array[RoomState] = []
	var full: Array[RoomState] = []
	for room: RoomState in state.base.rooms:
		if not PowerRules.is_standing(room) or StaffRules.slots(state, room) == 0:
			continue
		if StaffRules.slot_role(state, room) == role:
			(open if StaffRules.free_slots(state, room) > 0 else full).append(room)
	return open + full


## The Unassigned people on base who can fill an empty slot of [param room], in roster order.
static func people_for(state: GameState, room: RoomState) -> Array[PersonState]:
	if StaffRules.free_slots(state, room) <= 0 or not PowerRules.is_standing(room):
		return []
	return StaffRules.unassigned_of_role(state, StaffRules.slot_role(state, room))


## Everyone on base of the role of [param room]'s places who is not already in it: Unassigned
## people first, then those working in another room, then those on a team (who cannot be picked),
## each in roster order.
static func candidates_for(state: GameState, room: RoomState) -> Array[PersonState]:
	var role: StringName = StaffRules.slot_role(state, room)
	var free: Array[PersonState] = []
	var busy: Array[PersonState] = []
	var away: Array[PersonState] = []
	for person: PersonState in state.staff.people:
		if person.role != role or person.room_id == room.id:
			continue
		if not person.is_on_base(state.clock.tick):
			continue
		if StaffRules.is_on_team(state, person.id):
			away.append(person)
		elif person.is_assigned():
			busy.append(person)
		else:
			free.append(person)
	return free + busy + away
