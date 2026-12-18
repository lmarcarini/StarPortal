class_name StartingStaff
extends RefCounted
## Builds the crew a new game starts with (docs/content/m26-staff-and-money.md section 7, then
## docs/content/location-record.md section 1): nobody, since M14-01. CREW holds the entries
## (fixed names, the analyst in the Control Room) and stays for the roster code; everyone else
## starts Unassigned and is staffed by hand (owner decision 2026-12-17). Each appearance
## record is seeded from the fixed name (M8-01). Pure: depends only on the base and the
## BalanceConfig.
## Bible: docs/content/m26-staff-and-money.md section 7

## Scientist role id.
const SCIENTIST: StringName = &"role_scientist"
## Engineer role id.
const ENGINEER: StringName = &"role_engineer"
## Analyst role id.
const ANALYST: StringName = &"role_analyst"
## Soldier role id (M3, docs/content/m3-beyond-the-ring.md section 4).
const SOLDIER: StringName = &"role_soldier"
## Medic role id (M3, section 4).
const MEDIC: StringName = &"role_medic"
## Def id of the room the analyst starts in.
const CONTROL_ROOM_DEF: StringName = &"room_control"
## The crew, as [name, role id, skill, starts in the Control Room, sex]. Empty since M14-01:
## nobody is hired at the start (the player recruits from the candidate list).
const CREW: Array = []


## Returns the starting StaffState for [param base] under [param balance]: CREW on base from
## tick 0, salaries from StaffRules.salary_for_skill(), the analyst in [param base]'s Control
## Room (Unassigned when it has none).
static func build(base: BaseState, balance: BalanceConfig, crew: Array = CREW) -> StaffState:
	var staff := StaffState.new()
	var control_id: StringName = _control_room_id(base)
	for entry: Array in crew:
		var person := PersonState.new()
		person.name = entry[0]
		person.role = entry[1]
		person.skill = entry[2]
		person.salary_k = StaffRules.salary_for_skill(balance, person.skill)
		var sex: String = entry[4]
		person.appearance = AppearanceRules.roll_seeded(
			person.name, AppearanceRules.field_for_role(person.role), sex
		)
		var in_control: bool = entry[3]
		if in_control:
			person.room_id = control_id
		staff.add_person(person)
	return staff


static func _control_room_id(base: BaseState) -> StringName:
	for room: RoomState in base.rooms:
		if room.def_id == CONTROL_ROOM_DEF:
			return room.id
	return &""
