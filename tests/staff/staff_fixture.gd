class_name StaffFixture
extends RefCounted
## Shared setup for the staff-effect tests: people of a role and skill assigned straight to a
## room (no slot or bed checks), so a test sets the exact total skill it needs.
## Bible: docs/content/m26-staff-and-money.md section 3


## Adds one person of [param role] per entry of [param skills] to [param state]'s roster, on
## base and assigned to [param room]. Returns them.
static func assign(
	state: GameState, room: RoomState, role: StringName, skills: Array[int]
) -> Array[PersonState]:
	var added: Array[PersonState] = []
	for skill: int in skills:
		var person := PersonState.new()
		person.name = "Test %d" % state.staff.next_person_number
		person.role = role
		person.skill = skill
		person.salary_k = 15 + 5 * skill
		person.room_id = room.id
		state.staff.add_person(person)
		added.append(person)
	return added


## Assigns engineers of [param skills] to [param workshop].
static func engineers(state: GameState, workshop: RoomState, skills: Array[int]) -> void:
	assign(state, workshop, StartingStaff.ENGINEER, skills)


## Assigns scientists of [param skills] to [param lab].
static func scientists(state: GameState, lab: RoomState, skills: Array[int]) -> void:
	assign(state, lab, StartingStaff.SCIENTIST, skills)


## Puts everyone assigned to [param room] on its first cell, as if they had arrived (fixtures
## that make a room appear out of reach of the base's paths).
static func seat(state: GameState, room: RoomState) -> void:
	var at: Vector3i = WalkRules.first_cell(state, room)
	for person: PersonState in StaffRules.assigned(state, room):
		if person.has_position():
			person.place(at)
			person.walk_state = PersonState.WalkState.AT_ROOM


## Assigns the Unassigned people on base of [param room]'s role to its free slots, in roster
## order (the hand staffing a test needs once nothing is assigned automatically).
static func fill(state: GameState, room: RoomState) -> void:
	var waiting: Array[PersonState] = StaffRules.unassigned_of_role(
		state, StaffRules.slot_role(state, room)
	)
	for index: int in mini(waiting.size(), StaffRules.free_slots(state, room)):
		StaffChanges.assign(state, waiting[index], room)
