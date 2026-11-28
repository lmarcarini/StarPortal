class_name PurposeRules
extends RefCounted
## The expedition purposes of M9 (docs/content/m9-expeditions-first.md section 4): the leader's
## role sets what the team goes to do. Soldier: Military; scientist: Scientific; engineer:
## Salvage; analyst: Archaeological; medic: Contact. Field days per purpose are
## ExpeditionState.PURPOSE_DAYS. Pure static.
## Bible: docs/content/m9-expeditions-first.md section 4

## Purpose of each leader role.
const BY_ROLE: Dictionary[StringName, ExpeditionState.Purpose] = {
	StartingStaff.SOLDIER: ExpeditionState.Purpose.MILITARY,
	StartingStaff.SCIENTIST: ExpeditionState.Purpose.SCIENTIFIC,
	StartingStaff.ENGINEER: ExpeditionState.Purpose.SALVAGE,
	StartingStaff.ANALYST: ExpeditionState.Purpose.ARCHAEOLOGICAL,
	StartingStaff.MEDIC: ExpeditionState.Purpose.CONTACT,
}


## The purpose a leader of [param role] sets; NONE for a role with no purpose.
static func of_role(role: StringName) -> ExpeditionState.Purpose:
	return BY_ROLE.get(role, ExpeditionState.Purpose.NONE)


## The purpose [param pick]'s leader sets in [param state]; NONE with no leader.
static func of_pick(state: GameState, pick: TeamPick) -> ExpeditionState.Purpose:
	var leader: PersonState = state.staff.find_person(pick.leader_id)
	return ExpeditionState.Purpose.NONE if leader == null else of_role(leader.role)


## The saved name of [param purpose] ("military", ...).
static func name_of(purpose: int) -> String:
	var names: Array[String] = ExpeditionState.PURPOSE_NAMES
	return names[clampi(purpose, 0, names.size() - 1)]


## The purpose saved as [param saved_name]; NONE when unknown.
static func from_name(saved_name: String) -> ExpeditionState.Purpose:
	return maxi(0, ExpeditionState.PURPOSE_NAMES.find(saved_name)) as ExpeditionState.Purpose


## The field days of [param purpose] (doubled on [param long_stay]).
static func days(purpose: int, long_stay: bool = false) -> int:
	var table: Array[int] = ExpeditionState.PURPOSE_DAYS
	return table[clampi(purpose, 0, table.size() - 1)] * (2 if long_stay else 1)
