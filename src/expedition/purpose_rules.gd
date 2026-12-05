class_name PurposeRules
extends RefCounted
## The expedition purposes (docs/content/m9-expeditions-first.md section 4; location-record.md
## section 4, Step 4): the leader's role sets what the team goes to do. Soldier: Survey (Military
## until M12-02); scientist: Scientific; engineer: Salvage; analyst: Archaeological; medic:
## Contact, available from the start. Field days per purpose are ExpeditionState.PURPOSE_DAYS.
## Pure static.
## Bible: docs/content/m9-expeditions-first.md section 4; location-record.md section 4

## The saved name of the Survey before M12-02.
const OLD_SURVEY_NAME: String = "military"
## Purpose of each leader role.
const BY_ROLE: Dictionary[StringName, ExpeditionState.Purpose] = {
	StartingStaff.SOLDIER: ExpeditionState.Purpose.SURVEY,
	StartingStaff.SCIENTIST: ExpeditionState.Purpose.SCIENTIFIC,
	StartingStaff.ENGINEER: ExpeditionState.Purpose.SALVAGE,
	StartingStaff.ANALYST: ExpeditionState.Purpose.ARCHAEOLOGICAL,
	StartingStaff.MEDIC: ExpeditionState.Purpose.CONTACT,
}


## The purpose a leader of [param role] sets; NONE for a role with no purpose.
static func of_role(role: StringName) -> ExpeditionState.Purpose:
	return BY_ROLE.get(role, ExpeditionState.Purpose.NONE)


## The leader's role of [param purpose]; &"" for NONE.
static func role_of(purpose: int) -> StringName:
	for role: StringName in BY_ROLE:
		if BY_ROLE[role] == purpose:
			return role
	return &""


## The purpose [param pick]'s leader sets in [param state]; NONE with no leader.
static func of_pick(state: GameState, pick: TeamPick) -> ExpeditionState.Purpose:
	var leader: PersonState = state.staff.find_person(pick.leader_id)
	return ExpeditionState.Purpose.NONE if leader == null else of_role(leader.role)


## The saved name of [param purpose] ("survey", ...).
static func name_of(purpose: int) -> String:
	var names: Array[String] = ExpeditionState.PURPOSE_NAMES
	return names[clampi(purpose, 0, names.size() - 1)]


## The purpose saved as [param saved_name]; NONE when unknown. "military" (Log lines written
## before M12-02) reads as SURVEY.
static func from_name(saved_name: String) -> ExpeditionState.Purpose:
	if saved_name == OLD_SURVEY_NAME:
		return ExpeditionState.Purpose.SURVEY
	return maxi(0, ExpeditionState.PURPOSE_NAMES.find(saved_name)) as ExpeditionState.Purpose


## The field days of [param purpose] (doubled on [param long_stay]).
static func days(purpose: int, long_stay: bool = false) -> int:
	var table: Array[int] = ExpeditionState.PURPOSE_DAYS
	return table[clampi(purpose, 0, table.size() - 1)] * (2 if long_stay else 1)
