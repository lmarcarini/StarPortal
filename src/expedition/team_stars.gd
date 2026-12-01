class_name TeamStars
extends RefCounted
## The team's stars (M10-05, docs/content/m10-many-teams.md section 4): one row per profession
## and the check it covers: Military (soldier), Science (scientist), Salvage (engineer),
## Archaeology (analyst) and Medical (medic). A row's stars are the check skill of its best
## member (InjuryRules.check_skill: a seriously injured person counts as 1) plus half a star per
## backup (FieldCheck.backups: the others of the profession, not seriously injured), at most 5;
## 0 with nobody of the profession. Half a star is the +5% a backup adds to the roll. Pure.
## Bible: docs/content/m10-many-teams.md section 4

## The professions, in row order.
const ROLES: Array[StringName] = [
	StartingStaff.SOLDIER,
	StartingStaff.SCIENTIST,
	StartingStaff.ENGINEER,
	StartingStaff.ANALYST,
	StartingStaff.MEDIC,
]
## Text key of each row's check, by ROLES index.
const CHECK_KEYS: Array[String] = [
	"TEAM_STARS_MILITARY",
	"TEAM_STARS_SCIENCE",
	"TEAM_STARS_SALVAGE",
	"TEAM_STARS_ARCHAEOLOGY",
	"TEAM_STARS_MEDICAL",
]
## Most stars a row shows.
const MAX_STARS: float = 5.0
## Stars each backup adds.
const BACKUP_STARS: float = 0.5


## One row of the panel.
class Row:
	extends RefCounted
	## The profession (StartingStaff role id).
	var role: StringName = &""
	## Text key of the check (CHECK_KEYS).
	var check_key: String = ""
	## Stars, 0 to MAX_STARS in halves.
	var stars: float = 0.0
	## The member who would roll the check; &"" with nobody of the profession.
	var roller_id: StringName = &""
	## The roller's check skill (rank; 1 while seriously injured); 0 with nobody.
	var skill: int = 0
	## The backups of the roller.
	var backups: int = 0
	## The leader's profession: the trip's own purpose.
	var is_purpose: bool = false
	## The trip's field events roll this profession (PurposeLook.checked_roles).
	var is_checked: bool = false
	## Some field event rolls this profession at all (none roll analysts yet: Inhabitants has none).
	var has_checks: bool = false

	## True when the trip checks this profession and nobody on the team has it.
	func is_weak() -> bool:
		return is_checked and roller_id.is_empty()


## The rows for the team of [param people] (person ids, leader first) in [param state], on a
## trip of [param purpose].
static func rows(state: GameState, people: Array[StringName], purpose: int) -> Array[Row]:
	var members: Array[PersonState] = []
	for person_id: StringName in people:
		var person: PersonState = state.staff.find_person(person_id)
		if person != null:
			members.append(person)
	var leader_role: StringName = members[0].role if not members.is_empty() else &""
	var checked: Array[StringName] = checked_roles(purpose)
	var rolled: Array[StringName] = rolled_roles()
	var found: Array[Row] = []
	for index: int in ROLES.size():
		var row: Row = row_for(members, ROLES[index])
		row.check_key = CHECK_KEYS[index]
		row.is_purpose = row.role == leader_role
		row.is_checked = row.role in checked
		row.has_checks = row.role in rolled
		found.append(row)
	return found


## The row of [param role] for [param members]: its roller, backups and stars.
static func row_for(members: Array[PersonState], role: StringName) -> Row:
	var row := Row.new()
	row.role = role
	var roller: PersonState = FieldCheck.roller(members, role)
	if roller == null:
		return row
	row.roller_id = roller.id
	row.skill = FieldCheck.skill_of(roller)
	row.backups = FieldCheck.backups(members, role, roller)
	row.stars = stars_of(row.skill, row.backups)
	return row


## Stars for a roller of [param skill] with [param backups].
static func stars_of(skill: int, backups: int) -> float:
	return minf(MAX_STARS, skill + BACKUP_STARS * maxi(0, backups))


## The roles the field events of [param purpose] roll, in pool order; none for NONE.
static func checked_roles(purpose: int) -> Array[StringName]:
	var roles: Array[StringName] = []
	if purpose == ExpeditionState.Purpose.NONE:
		return roles
	for def: FieldEventDef in FieldEvents.all():
		var fits: bool = def.purposes.is_empty() or purpose in def.purposes
		if fits and not def.role in roles:
			roles.append(def.role)
	return roles


## The roles any field event rolls.
static func rolled_roles() -> Array[StringName]:
	var roles: Array[StringName] = []
	for def: FieldEventDef in FieldEvents.all():
		if not def.role in roles:
			roles.append(def.role)
	return roles
