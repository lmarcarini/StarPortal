class_name DebriefText
extends RefCounted
## The words of the team report's details (owner request 2026-12-10: the icon-only report was hard
## to read; the outcome is DebriefOutcome's): the trip in one line (purpose,
## world, days, dates), each finding named, what each profession added to the world report, and each
## member's state. Reads the debrief and its trip page; pure, translated with the
## TranslationServer so it stays static.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)

## The colour of each outcome.
const COLOURS: Array[Color] = [
	Color8(127, 214, 138),
	Color8(229, 83, 61),
	Color8(217, 184, 74),
	Color8(217, 184, 74),
	Color8(229, 83, 61)
]
## The name of each finding icon.
const FINDING_KEYS: Dictionary[StringName, StringName] = {
	&"surveyed": &"DEBRIEF_FOUND_SURVEYED",
	&"threat": &"DEBRIEF_FOUND_THREAT",
	&"eye": &"DEBRIEF_FOUND_LEADS",
	&"list": &"DEBRIEF_FOUND_ADDRESS",
	&"hail": &"DEBRIEF_FOUND_CONTACT",
	&"office": &"DEBRIEF_FOUND_REPORT",
	&"canister": &"DEBRIEF_FOUND_OBJECT",
}


## "Archaeological · SILL · T-3".
static func trip_line(debrief: DebriefRules.Debrief, world_name: String) -> String:
	var parts: PackedStringArray = []
	if debrief.purpose != ExpeditionState.Purpose.NONE:
		parts.append(ExpeditionText.purpose_name(debrief.purpose))
	if not world_name.is_empty():
		parts.append(world_name)
	if debrief.page != null and debrief.page.number > 0:
		parts.append("T-%d" % debrief.page.number)
	return " · ".join(parts)


## "2 days in the field · 3 Jan to 5 Jan"; "" when nothing is known.
static func time_line(debrief: DebriefRules.Debrief) -> String:
	var parts: PackedStringArray = []
	if debrief.days > 0:
		parts.append(days_line(debrief.days))
	var page: TripPage = debrief.page
	if page != null and page.ended_tick >= 0:
		var dates: Dictionary = {
			"from": CommandText.short_date(page.departed_tick),
			"to": CommandText.short_date(page.ended_tick),
		}
		parts.append(_tr(&"DEBRIEF_DATES").format(dates))
	return " · ".join(parts)


## "1 day in the field", "2 days in the field".
static func days_line(days: int) -> String:
	var key: StringName = &"RECORD_TRIP_ONE_DAY" if days == 1 else &"RECORD_TRIP_DAYS"
	return _tr(key).format({"n": days})


## The name of finding [param id]: "World surveyed".
static func finding(id: StringName) -> String:
	var key: StringName = FINDING_KEYS.get(id, StringName("HW_ICON_" + String(id).to_upper()))
	return _tr(key)


## "1 specimen of alien life", "2 specimens of alien life".
static func specimens(count: int) -> String:
	var key: StringName = &"DEBRIEF_SPECIMEN" if count == 1 else &"DEBRIEF_SPECIMENS"
	return _tr(key).format({"n": count})


## What each profession added to the world report, in team order (noise audit, 2026-12-12:
## a count per profession, not every field): ["Scientist +7", "Medic +2"].
static func added_by_role(page: TripPage) -> PackedStringArray:
	var out: PackedStringArray = []
	var counts: Dictionary[String, int] = added_counts(page)
	for role: String in counts:
		var fields: Dictionary = {
			"role": PersonnelText.role_name(StringName(role)), "n": counts[role]
		}
		out.append(_tr(&"DEBRIEF_ADDED_ROLE").format(fields))
	return out


## The number of world report fields each profession on [param page] added, without repeats
## within a profession, by role id in team order; professions that added nothing are left out.
static func added_counts(page: TripPage) -> Dictionary[String, int]:
	var fields: Dictionary[String, Array] = {}
	if page == null:
		return {}
	for person: Dictionary in page.people:
		var role: String = str(person.get("role", ""))
		var saved: Variant = page.added.get(str(person.get("id", "")), [])
		var names: Array = saved if saved is Array else []
		var known: Array = fields.get(role, [])
		for fact_name: Variant in names:
			if WorldReport.FACT_NAMES.has(str(fact_name)) and not str(fact_name) in known:
				known.append(str(fact_name))
		fields[role] = known
	var counts: Dictionary[String, int] = {}
	for role: String in fields:
		if not fields[role].is_empty():
			counts[role] = fields[role].size()
	return counts


## The state of member [param person_id] after the trip: "Fit", "Light injury", "Serious injury",
## "Critical injury", "Did not survive", or "Missing" for a lost team. [param person] is their
## roster entry, null when they are no longer on it.
static func status(debrief: DebriefRules.Debrief, person_id: String, person: PersonState) -> String:
	var injury: String = _injury(debrief, person_id, person)
	if injury.is_empty():
		var missing: bool = debrief.outcome == DebriefRules.Outcome.LOST or person == null
		return _tr(&"DEBRIEF_MISSING" if missing else &"DEBRIEF_FIT")
	return _tr(StringName("DEBRIEF_INJURY_" + injury.to_upper()))


## The colour of [param person_id]'s state (as status()).
static func status_colour(
	debrief: DebriefRules.Debrief, person_id: String, person: PersonState
) -> Color:
	var injury: String = _injury(debrief, person_id, person)
	if injury.is_empty():
		var missing: bool = debrief.outcome == DebriefRules.Outcome.LOST or person == null
		return COLOURS[DebriefRules.Outcome.LOST] if missing else COLOURS[0]
	return COLOURS[DebriefRules.Outcome.EARLY] if injury == "light" else COLOURS[1]


## The role line of a member: "Leader · Soldier" or "Medic".
static func role_line(role: StringName, leader: bool) -> String:
	var name: String = PersonnelText.role_name(role)
	return _tr(&"DEBRIEF_LEADER").format({"role": name}) if leader else name


static func _injury(
	debrief: DebriefRules.Debrief, person_id: String, person: PersonState
) -> String:
	if debrief.page != null and debrief.page.injuries.has(person_id):
		return str(debrief.page.injuries[person_id])
	if person == null:
		return ""
	return PersonState.INJURY_NAMES[person.injury] if person.is_injured() else ""


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
