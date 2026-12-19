class_name StudySubjects
extends RefCounted
## The six study subjects of a location's record (docs/content/m18-simple-record.md section 4):
## Threats, Terrain, Life, Resources, Hydrology and Ruins. Each is a set of report facts; a subject
## is on file once any of its facts is (WorldReportRules.is_on_file). Threats is studied only by a
## Survey (the soldier-led purpose); the rest by every profession whose fields
## (ProfessionReturns.FIELDS) hold any of the subject's facts. Pure static.
## Bible: docs/content/m18-simple-record.md section 4

## The six subjects, in display order.
enum Subject { THREATS, TERRAIN, LIFE, RESOURCES, HYDROLOGY, RUINS }

const _F := WorldReport.Fact
## The facts of each subject.
const FACTS: Dictionary[Subject, Array] = {
	Subject.THREATS: [_F.THREAT],
	Subject.TERRAIN: [_F.TERRAIN, _F.RING_SITE, _F.LANDMARKS],
	Subject.LIFE: [_F.PLANTS, _F.ANIMALS, _F.BIOLOGICAL_RESOURCES],
	Subject.RESOURCES: [_F.MINERALS, _F.WORKABLE, _F.RARE_MATERIAL, _F.ENERGY_POTENTIAL],
	Subject.HYDROLOGY: [_F.WATER],
	Subject.RUINS: [_F.STRUCTURES, _F.INSCRIPTIONS, _F.TARGETS],
}
## Caption keys, indexed by Subject.
const CAPTION_KEYS: Array[StringName] = [
	&"STUDY_THREATS",
	&"STUDY_TERRAIN",
	&"STUDY_LIFE",
	&"STUDY_RESOURCES",
	&"STUDY_HYDROLOGY",
	&"STUDY_RUINS",
]
## Ink colour of each subject when on file, indexed by Subject.
const COLORS: Array[Color] = [
	Color8(165, 45, 35),
	Color8(140, 95, 40),
	Color8(45, 120, 75),
	Color8(110, 60, 140),
	Color8(35, 100, 170),
	Color8(95, 85, 70),
]
## Ink of a subject not on file (or that nobody on a team studies).
const GREY: Color = Color8(150, 142, 128)
## The professions in hover order.
const ROLE_ORDER: Array[StringName] = [
	StartingStaff.SOLDIER,
	StartingStaff.ENGINEER,
	StartingStaff.SCIENTIST,
	StartingStaff.MEDIC,
	StartingStaff.ANALYST,
]


## Every subject, in display order.
static func all() -> Array[Subject]:
	var subjects: Array[Subject] = []
	for subject: int in Subject.values():
		subjects.append(subject as Subject)
	return subjects


## True once any fact of [param subject] is on file in [param report].
static func on_file(report: WorldReport, subject: Subject) -> bool:
	for fact: WorldReport.Fact in FACTS[subject]:
		if WorldReportRules.is_on_file(report, fact):
			return true
	return false


## The professions that study [param subject] on any trip (none for Threats: only a Survey).
static func roles_for(subject: Subject) -> Array[StringName]:
	var roles: Array[StringName] = []
	if subject == Subject.THREATS:
		return roles
	for role: StringName in ROLE_ORDER:
		var fields: Array = ProfessionReturns.FIELDS.get(role, [])
		for fact: WorldReport.Fact in FACTS[subject]:
			if fields.has(fact):
				roles.append(role)
				break
	return roles


## The subjects a team of [param roles] on a trip of [param purpose] studies, in display order.
static func studied_by(roles: Array[StringName], purpose: int) -> Array[Subject]:
	var studied: Array[Subject] = []
	for subject: Subject in all():
		if subject == Subject.THREATS:
			if purpose == ExpeditionState.Purpose.SURVEY:
				studied.append(subject)
			continue
		for role: StringName in roles_for(subject):
			if roles.has(role):
				studied.append(subject)
				break
	return studied


## Translation key of [param subject]'s caption.
static func caption_key(subject: Subject) -> StringName:
	return CAPTION_KEYS[subject]
