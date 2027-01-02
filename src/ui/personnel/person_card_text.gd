class_name PersonCardText
extends RefCounted
## The lines of the card shown over a person in the 3D Base and the Gate hall (owner playtest
## 2026-12-09): name; role, skill and lean (Base or Field); where they are assigned
## (PersonnelText.where, injury included); and what they are doing now
## ("At work", "Walking to rest", "On a break", "Called to the Gate Room"). Pure: reads the
## state, never changes it.
## Bible: docs/content/m26-staff-and-money.md section 6

## Activity keys by PersonState.Purpose (as int), while at their room and while walking.
const AT_KEYS: Array[StringName] = [
	&"STAFF_ACT_WORK", &"STAFF_ACT_REST", &"STAFF_ACT_DRIFT", &"STAFF_ACT_MUSTER", &"STAFF_ACT_HOME"
]
const WALK_KEYS: Array[StringName] = [
	&"STAFF_ACT_WALK_WORK",
	&"STAFF_ACT_WALK_REST",
	&"STAFF_ACT_DRIFT",
	&"STAFF_ACT_WALK_MUSTER",
	&"STAFF_ACT_WALK_HOME",
]


## The card's lines for [param person_id] in [param state]; empty for an unknown person.
static func lines(state: GameState, person_id: StringName) -> Array[String]:
	var found: Array[String] = []
	var person: PersonState = state.staff.find_person(person_id) if state != null else null
	if person == null:
		return found
	found.append(person.name)
	var role: String = PersonnelText.role_name(person.role)
	var role_line: String = "%s · %s" % [role, PersonnelText.skill(person.skill)]
	var lean: String = PersonnelText.lean_name(person.lean)
	found.append(role_line if lean.is_empty() else "%s · %s" % [role_line, lean])
	found.append(PersonnelText.where(state, person))
	found.append(activity(state, person))
	return found


## The lines of the STAFF mode's card (StaffCard) for [param person] in [param state]: an injury
## the base knows of first, then where they work, what they are doing now, where they do better
## and their pay. A line with nothing to say is left out.
static func summary(state: GameState, person: PersonState) -> Array[String]:
	var found: Array[String] = []
	for line: String in [
		PersonnelText.injury(state, person),
		PersonnelText.place(state, person),
		activity(state, person),
		PersonnelText.lean_hint(person.lean),
		PersonnelText.salary(person.salary_k),
	]:
		if not line.is_empty():
			found.append(line)
	return found


## What [param person] is doing now in [param state], in words.
static func activity(state: GameState, person: PersonState) -> String:
	if not person.is_on_base(state.clock.tick):
		return ""
	if person.walk_state == PersonState.WalkState.AWAY:
		return _tr(&"STAFF_ACT_AWAY")
	var index: int = clampi(int(person.purpose), 0, AT_KEYS.size() - 1)
	var walking: bool = person.walk_state == PersonState.WalkState.WALKING
	return _tr(WALK_KEYS[index] if walking else AT_KEYS[index])


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
