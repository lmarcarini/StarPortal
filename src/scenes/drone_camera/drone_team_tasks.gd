class_name DroneTeamTasks
extends RefCounted
## Who does what of an expedition team in the Drone's picture: each person one movement of
## [PersonField], from their profession and from what the mission is for. A soldier guards; the
## others do their own work or help with the mission's, no two the same while there is a choice.
## Pure: the same people, purpose and seed always get the same tasks.
## Bible: docs/content/location-record.md section 4 (A team in the picture)

## Standing still to wait: a team in trouble, or someone hurt with nobody to tend them.
const WAIT: StringName = &"idle"
## Sitting on the ground, hurt, while a medic works beside them.
const SIT: StringName = &"rest"
const TEND: StringName = PersonField.KIT

## What each profession does out on a world, the most typical first.
const BY_ROLE: Dictionary[StringName, Array] = {
	StartingStaff.SOLDIER: [PersonField.GUARD, PersonField.SCAN],
	StartingStaff.SCIENTIST: [PersonField.SAMPLE, PersonField.SCOPE, PersonField.TABLET],
	StartingStaff.ENGINEER: [PersonField.LAPTOP, PersonField.SCOPE, PersonField.KIT],
	StartingStaff.ANALYST: [PersonField.PHOTO, PersonField.NOTES, PersonField.BRUSH],
	StartingStaff.MEDIC: [PersonField.TABLET, PersonField.KIT, PersonField.SAMPLE],
}
## What anybody but a soldier may do as well, by what the mission is for.
const BY_PURPOSE: Dictionary[ExpeditionState.Purpose, Array] = {
	ExpeditionState.Purpose.SURVEY: [PersonField.SCAN, PersonField.PHOTO, PersonField.LOOK],
	ExpeditionState.Purpose.SCIENTIFIC: [PersonField.SAMPLE, PersonField.TABLET],
	ExpeditionState.Purpose.SALVAGE: [PersonField.KIT, PersonField.LAPTOP],
	ExpeditionState.Purpose.ARCHAEOLOGICAL: [PersonField.BRUSH, PersonField.PHOTO],
	ExpeditionState.Purpose.CONTACT: [PersonField.LOOK, PersonField.NOTES],
}
## What a leader does, who stays on their feet, besides what fits of their profession's.
const LEADING: Array[StringName] = [PersonField.RADIO, PersonField.TABLET]
## What somebody of no known profession does, or when everything else is taken.
const ANYBODY: Array[StringName] = [
	PersonField.LOOK, PersonField.PHOTO, PersonField.TABLET, PersonField.NOTES, PersonField.SCAN
]
## What is done standing, with nothing on the ground: it can be done anywhere.
const ON_FOOT: Array[StringName] = [
	PersonField.PHOTO,
	PersonField.SCAN,
	PersonField.TABLET,
	PersonField.NOTES,
	PersonField.LOOK,
	PersonField.RADIO,
]


## The task of each of [param people], the leader first, on a mission for [param purpose];
## [param seed_value] makes two visits differ.
static func deal(
	people: Array[PersonState], purpose: ExpeditionState.Purpose, seed_value: int
) -> Array[StringName]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tasks: Array[StringName] = []
	var carer: int = carer_of(people)
	for index: int in people.size():
		if index == carer:
			tasks.append(TEND)
		elif people[index].is_injured():
			tasks.append(SIT if carer >= 0 and index == patient_of(people) else WAIT)
		else:
			tasks.append(_pick(_choices(people[index].role, purpose, index == 0), tasks, rng))
	return tasks


## The medic who tends the hurt among [param people], as an index; -1 when nobody is hurt or no
## medic is well.
static func carer_of(people: Array[PersonState]) -> int:
	if patient_of(people) < 0:
		return -1
	for index: int in people.size():
		if people[index].role == StartingStaff.MEDIC and not people[index].is_injured():
			return index
	return -1


## The worst hurt of [param people], as an index; -1 when everybody is well.
static func patient_of(people: Array[PersonState]) -> int:
	var worst: int = -1
	for index: int in people.size():
		if not people[index].is_injured():
			continue
		if worst < 0 or people[index].injury > people[worst].injury:
			worst = index
	return worst


## Who walks between two places with their [param tasks], as an index: the first after the leader
## whose task can be done anywhere; -1 for nobody.
static func walker_of(tasks: Array[StringName]) -> int:
	for index: int in range(1, tasks.size()):
		if ON_FOOT.has(tasks[index]):
			return index
	return -1


static func _choices(
	role: StringName, purpose: ExpeditionState.Purpose, is_leader: bool
) -> Array[StringName]:
	var own: Array = BY_ROLE.get(role, ANYBODY)
	var helping: Array = BY_PURPOSE.get(purpose, [])
	var found: Array[StringName] = []
	found.assign(own)
	if is_leader:
		found = found.filter(func(task: StringName) -> bool: return ON_FOOT.has(task))
		found.append_array(LEADING)
	elif role != StartingStaff.SOLDIER:
		found.append_array(helping)
	return found


## One of [param choices] nobody has in [param taken]. A guard is never left out for another task.
static func _pick(
	choices: Array[StringName], taken: Array[StringName], rng: RandomNumberGenerator
) -> StringName:
	if choices.has(PersonField.GUARD) and not taken.has(PersonField.GUARD):
		return PersonField.GUARD
	var open: Array[StringName] = []
	for task: StringName in choices:
		if not taken.has(task):
			open.append(task)
	if open.is_empty():
		open = ANYBODY.filter(func(task: StringName) -> bool: return not taken.has(task))
	if open.is_empty():
		open = choices
	return open[rng.randi_range(0, open.size() - 1)]
