class_name TeamStars
extends RefCounted
## The team's stars per threat category (M12-03, docs/content/location-record.md section 3; the
## stars themselves from M10-05, m10-many-teams.md section 4): one row per check category the
## player sees (Inhabitants once people have been found anywhere), each rolled by the category's
## lead profession (FieldEventDef.lead_role: the Engineer leads two), then the Medic's passive row
## (a medic softens serious injuries). A row's stars are the check skill of its best member
## (InjuryRules.check_skill: a seriously injured person counts as 1) plus half a star per backup
## (FieldCheck.backups), at most 5; 0 with nobody of the profession. Half a star is the +5% a
## backup adds to the roll. Each category row carries what the base knows of that threat on the
## destination (KnownThreats) and lights a red lamp when there is a known threat (the top of an
## estimate, above None) and the stars are below its level plus LAMP_MARGIN: a rank equal to the
## level rolls only about 35-50%, so the lamp asks for one star more (owner, 2026-12-03). Pure.
## Bible: docs/content/location-record.md section 3; m10-many-teams.md section 4

## Text key of the Medic's passive row.
const MEDICAL_KEY: String = "TEAM_STARS_MEDICAL"
## Most stars a row shows.
const MAX_STARS: float = 5.0
## Stars each backup adds.
const BACKUP_STARS: float = 0.5
## Stars a row needs above the known threat level to keep its lamp off.
const LAMP_MARGIN: float = 1.0
## Category of the Medic's passive row (no threat category).
const PASSIVE: int = -1


## One row of the panel.
class Row:
	extends RefCounted
	## The threat category (ThreatRules.Category); PASSIVE for the Medic's row.
	var category: int = PASSIVE
	## The profession rolling it (StartingStaff role id).
	var role: StringName = &""
	## Text key of the row's name.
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
	## What the base knows of the category on the destination.
	var known: KnownThreats.Known = KnownThreats.Known.new()

	## True for the Medic's passive row.
	func is_passive() -> bool:
		return category == PASSIVE

	## True when a threat is known (the top of its range above None) and the stars are below
	## its level plus LAMP_MARGIN: the red lamp.
	func has_lamp() -> bool:
		if is_passive() or not known.is_known() or known.high <= ThreatRules.Level.NONE:
			return false
		return stars < known.high + LAMP_MARGIN

	## True when the row shows a red lamp (the sheet lists it as a weak spot).
	func is_weak() -> bool:
		return has_lamp()


## The rows for the team of [param people] (person ids, leader first) in [param state], against
## what is known of [param world_id] (&"" for no destination: nothing known).
static func rows(
	state: GameState, people: Array[StringName], world_id: StringName = &""
) -> Array[Row]:
	var members: Array[PersonState] = []
	for person_id: StringName in people:
		var person: PersonState = state.staff.find_person(person_id)
		if person != null:
			members.append(person)
	var leader_role: StringName = members[0].role if not members.is_empty() else &""
	var found: Array[Row] = []
	for category: ThreatRules.Category in ThreatRules.visible_categories(
		state.worlds.people_found()
	):
		var row: Row = row_for(members, FieldEventDef.lead_role(category))
		row.category = category
		row.check_key = String(ThreatRules.category_key(category))
		row.is_purpose = row.role == leader_role
		if not world_id.is_empty():
			row.known = KnownThreats.of(state, world_id, category)
		found.append(row)
	var medic: Row = row_for(members, StartingStaff.MEDIC)
	medic.check_key = MEDICAL_KEY
	medic.is_purpose = medic.role == leader_role
	found.append(medic)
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
