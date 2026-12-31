class_name MusterRules
extends RefCounted
## Pure rules of teams mustering at the Gate Room (M16-07, docs/content/base-3d.md section 8).
## A person called to a team has purpose MUSTER: WalkSystem walks them to the Gate Room and keeps
## them there until they are released or sent. A team has gathered when every member stands in
## the Gate Room (people the base has not placed yet, or a base with no Gate Room, count as
## gathered, so a team can always go in a bare game). GO on a team that has not gathered marks it
## in ExpeditionsState.mustering; MusterDeparture.tick_departure() sends it in the tick the last
## one arrives, through the wormhole open to the world it was marked for. A wormhole that
## closes in the meantime leaves the team mustered; a team that can no longer go is released.
## Bible: docs/content/base-3d.md section 8


## The Gate Room, or null.
static func gate_room(state: GameState) -> RoomState:
	return WalkRules.first_room(state, WalkRules.GATE_DEF)


## True when [param person] has reached the Gate Room: standing in it and not walking.
static func in_gate_room(state: GameState, person: PersonState) -> bool:
	if not person.has_position() or person.walk_state != PersonState.WalkState.AT_ROOM:
		return false
	var here: RoomState = ShiftRules.room_at(state, person)
	return here != null and here.def_id == WalkRules.GATE_DEF


## True when every one of [param ids] is in the Gate Room (see the class description).
static func gathered(state: GameState, ids: Array[StringName]) -> bool:
	if gate_room(state) == null:
		return true
	for person_id: StringName in ids:
		var person: PersonState = state.staff.find_person(person_id)
		if person != null and person.has_position() and not in_gate_room(state, person):
			return false
	return true


## True when [param person] is in the Gate hall as far as the views go: standing in the Gate Room,
## or not on the plan (someone the base has not placed yet has no position). People walking
## through the Gate Room are not in the hall.
static func in_hall(state: GameState, person: PersonState) -> bool:
	if not person.has_position():
		return true
	return in_gate_room(state, person)


## Calls [param ids] to the Gate Room: their purpose becomes MUSTER and WalkSystem sends them.
static func call_team(state: GameState, ids: Array[StringName]) -> void:
	for person_id: StringName in ids:
		var person: PersonState = state.staff.find_person(person_id)
		if person != null:
			person.purpose = PersonState.Purpose.MUSTER
			person.stay_ticks = 0


## Sends [param ids] back to work or rest. A team marked to leave that one of them belonged to
## is dropped (the others stay called until they are released too).
static func release(state: GameState, ids: Array[StringName]) -> void:
	var marked: Array[StringName] = state.expeditions.mustering.pick.ids()
	for person_id: StringName in ids:
		if person_id in marked:
			state.expeditions.mustering.clear()
		var person: PersonState = state.staff.find_person(person_id)
		if person != null and person.purpose == PersonState.Purpose.MUSTER:
			person.purpose = PersonState.Purpose.WORK
			person.stay_ticks = 0


## Releases everyone called whom no team marked to leave and no mission order waits for: a loaded
## game has no mission sheet open that could still be calling them (GameSetup.build()).
static func release_strays(state: GameState) -> void:
	var wanted: Array[StringName] = state.expeditions.mustering.pick.ids()
	if state.expeditions.order.is_active():
		wanted.append_array(state.expeditions.order.pick.ids())
	for person: PersonState in state.staff.people:
		if person.purpose == PersonState.Purpose.MUSTER and not person.id in wanted:
			person.purpose = PersonState.Purpose.WORK
			person.stay_ticks = 0


## The team [param ids] is back through the Ring: whoever is still called (they left and came home
## before WalkSystem saw them go) walks home like anyone back.
static func come_back(state: GameState, ids: Array[StringName]) -> void:
	for person_id: StringName in ids:
		var person: PersonState = state.staff.find_person(person_id)
		if person != null and person.purpose == PersonState.Purpose.MUSTER:
			person.purpose = PersonState.Purpose.HOME
			person.stay_ticks = 0


## How many of [param ids] are not in the Gate Room yet, and the most ticks any of them has left
## to walk (a rough count: steps over their speed), as Vector2i(count, ticks).
static func on_the_way(state: GameState, ids: Array[StringName]) -> Vector2i:
	var count: int = 0
	var longest: int = 0
	var gate: RoomState = gate_room(state)
	if gate == null:
		return Vector2i.ZERO
	var target: Vector3i = WalkRules.first_cell(state, gate)
	for person_id: StringName in ids:
		var person: PersonState = state.staff.find_person(person_id)
		if person == null or not person.has_position() or in_gate_room(state, person):
			continue
		count += 1
		var steps: int = BasePaths.walking_distance(
			state.base, person.pos(), target, state.room_defs
		)
		var speed: int = WalkRules.cells_per_tick(state, person)
		longest = maxi(longest, ceili(float(maxi(steps, 0)) / float(speed)))
	return Vector2i(count, longest)


## The cell [param person] is held for by purpose, or WalkRules.NO_CELL when they are free: the
## Gate Room's first cell for a person called to it (a called person with no Gate Room is
## released); the Infirmary's for an injured person back from the Ring, when there is an
## Infirmary they can reach.
static func post_cell(state: GameState, person: PersonState) -> Vector3i:
	if person.purpose == PersonState.Purpose.MUSTER:
		var gate: RoomState = gate_room(state)
		if gate != null:
			return WalkRules.first_cell(state, gate)
		person.purpose = PersonState.Purpose.WORK
		return WalkRules.NO_CELL
	if person.purpose != PersonState.Purpose.HOME or not person.is_injured():
		return WalkRules.NO_CELL
	var care: RoomState = WalkRules.first_room(state, ExpeditionUnlock.INFIRMARY_DEF)
	if care == null or not person.has_position():
		return WalkRules.NO_CELL
	var target: Vector3i = WalkRules.first_cell(state, care)
	var steps: int = BasePaths.walking_distance(state.base, person.pos(), target, state.room_defs)
	return target if steps >= 0 else WalkRules.NO_CELL


## True when [param person] stands in the room of their post (see post_cell()).
static func at_post(state: GameState, person: PersonState) -> bool:
	var here: RoomState = ShiftRules.room_at(state, person)
	if here == null:
		return false
	var wanted: StringName = WalkRules.GATE_DEF
	if person.purpose != PersonState.Purpose.MUSTER:
		wanted = ExpeditionUnlock.INFIRMARY_DEF
	return here.def_id == wanted
