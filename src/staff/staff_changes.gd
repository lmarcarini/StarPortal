class_name StaffChanges
extends RefCounted
## The only code that moves people between rooms; call it from Command.apply() or
## SimSystem.tick() only. Each change posts staff_changed(reason, room def id, count) through
## the outbox. Staff never change power in M2.6, so nothing here touches RoomState.revision.
## Bible: docs/content/m26-staff-and-money.md sections 3 and 7

## staff_changed reason: a player assignment (count 1).
const ASSIGNED: StringName = &"assigned"
## staff_changed reason: a player unassignment (count 1; the room the person left).
const UNASSIGNED: StringName = &"unassigned"
## staff_changed reason: the first room of its type took the waiting crew (logged). No longer
## posted (staffing is always manual, owner decision 2026-12-17); kept so old saves' log
## entries still read.
const AUTO_ASSIGNED: StringName = &"auto_assigned"
## staff_changed reason: a room coming down released its people (logged).
const RELEASED: StringName = &"released"


## Puts [param person] in [param room] (validated with StaffRules.assign_error()).
static func assign(state: GameState, person: PersonState, room: RoomState) -> void:
	if person.room_id == room.id:
		return
	person.room_id = room.id
	state.events.post(&"staff_changed", [ASSIGNED, room.def_id, 1])


## Makes [param person] Unassigned.
static func unassign(state: GameState, person: PersonState) -> void:
	if not person.is_assigned():
		return
	var room: RoomState = state.base.find_room(person.room_id)
	person.room_id = &""
	var def_id: StringName = &"" if room == null else room.def_id
	state.events.post(&"staff_changed", [UNASSIGNED, def_id, 1])


## Makes everyone in [param rooms] Unassigned, posting one RELEASED event per room that had
## people (demolition: m26 card M2.6-05).
static func release(state: GameState, rooms: Array[RoomState]) -> void:
	for room: RoomState in rooms:
		var people: Array[PersonState] = StaffRules.assigned(state, room)
		for person: PersonState in people:
			person.room_id = &""
		if not people.is_empty():
			state.events.post(&"staff_changed", [RELEASED, room.def_id, people.size()])
