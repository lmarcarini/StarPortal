class_name ResearchPause
extends RefCounted
## Pure rules of why a research building makes no progress: the same checks as ResearchSystem
## and ResearchSpeed, but naming what stops the work. When several people are off for different
## reasons, the reason of the one likely back first is given.
## Bible: docs/content/research-and-progression.md section 3, docs/content/base-3d.md section 7

## What stops the work; NONE while it goes on. The staff reasons (from ON_THE_WAY on) are in
## the order they are preferred when people differ.
enum Reason {
	NONE,
	DAMAGED,
	NO_POWER,
	INTRUDERS,
	REQUIREMENT,
	NO_STAFF,
	ON_THE_WAY,
	RESTING,
	CALLED,
	INJURED,
	AWAY,
	NO_WAY_IN,
}


## Why nothing moves in the research building [param room] of [param state]. Intruders and a
## project's requirement count only while a project runs there; NONE for a room not standing.
static func reason(state: GameState, room: RoomState) -> Reason:
	if room == null or not PowerRules.is_standing(room):
		return Reason.NONE
	if room.damaged:
		return Reason.DAMAGED
	var def: RoomDef = state.room_defs.get(room.def_id)
	if not PowerRules.is_running(room, def):
		return Reason.NO_POWER
	var project: Reason = _project_reason(state, room)
	if project != Reason.NONE:
		return project
	return Reason.NONE if ResearchSpeed.speed(state, room) > 0 else _staff_reason(state, room)


## Why the project running in the building of id [param room_id] stands still, or NONE (also
## when none runs there).
static func of_bench(state: GameState, room_id: StringName) -> Reason:
	var bench: ResearchBench = state.research.bench_of(room_id)
	if bench == null or not bench.is_running():
		return Reason.NONE
	return reason(state, state.base.find_room(room_id))


## True when someone whose post is in [param room], of its own field, is off work to rest.
static func is_crew_resting(state: GameState, room: RoomState) -> bool:
	for person: PersonState in StaffRules.assigned(state, room):
		if person.role != StaffRules.slot_role(state, room):
			continue
		if _person_reason(state, person, room) == Reason.RESTING:
			return true
	return false


static func _project_reason(state: GameState, room: RoomState) -> Reason:
	var bench: ResearchBench = state.research.bench_of(room.id)
	if bench == null or not bench.is_running():
		return Reason.NONE
	if state.incursion.is_active():
		return Reason.INTRUDERS
	var def: ResearchDef = state.research_defs.get(bench.active)
	if def != null and ResearchRules.first_failing(state, def) != null:
		return Reason.REQUIREMENT
	return Reason.NONE


static func _staff_reason(state: GameState, room: RoomState) -> Reason:
	var found: Reason = Reason.NO_STAFF
	for person: PersonState in StaffRules.assigned(state, room):
		if person.role != StaffRules.slot_role(state, room):
			continue
		var theirs: Reason = _person_reason(state, person, room)
		if found == Reason.NO_STAFF or theirs < found:
			found = theirs
	return found


# Why [param person], assigned to [param room], is not at work in it.
static func _person_reason(state: GameState, person: PersonState, room: RoomState) -> Reason:
	if WalkRules.is_away(state, person, state.expeditions.away_ids()):
		return Reason.AWAY
	if person.is_injured():
		return Reason.INJURED
	if person.purpose == PersonState.Purpose.MUSTER:
		return Reason.CALLED
	if ShiftRules.resting(state, person):
		return Reason.RESTING
	var steps: int = BasePaths.walking_distance(
		state.base, person.pos(), WalkRules.first_cell(state, room), state.room_defs
	)
	return Reason.NO_WAY_IN if steps < 0 else Reason.ON_THE_WAY
