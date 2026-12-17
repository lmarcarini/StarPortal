class_name FieldReportRules
extends RefCounted
## What the Office desk's field reports show, read from the state (pure; owner, 2026-12-16):
## the most recently changed known worlds, each world's classification, the money its
## findings would bring if reported now, and its five subjects. A subject is one section of
## the location record (one profession's fields), inked once anything in it is known; its
## hover names who to send.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Folders on the desk at most; every record stays in the Worlds drawer.
const SHOWN: int = 3
## The subjects in order, as {id: [icon, profession]}.
const SUBJECTS: Dictionary[StringName, Array] = {
	&"site": [&"pin", StartingStaff.SOLDIER],
	&"terrain": [&"peaks", StartingStaff.ENGINEER],
	&"environment": [&"weather", StartingStaff.SCIENTIST],
	&"water": [&"drop", StartingStaff.MEDIC],
	&"ruins": [&"column", StartingStaff.ANALYST],
}
## Tab colours by classification level (RecordThreats.highest_known; None and Low are green).
const CLASS_COLORS: Array[Color] = [
	Color8(86, 150, 84), Color8(86, 150, 84), Color8(214, 150, 46), Color8(186, 58, 40)
]
## Tab colour while unclassified.
const UNCLASSIFIED: Color = Color8(150, 146, 132)


## One subject of a world: how many of its fields are known, out of how many.
class Subject:
	extends RefCounted
	var id: StringName = &""
	var icon: StringName = &""
	var role: StringName = &""
	var known: int = 0
	var total: int = 0


## The known worlds (status above UNKNOWN; never home), the most recently changed first, at
## most [constant SHOWN].
static func recent_worlds(state: GameState) -> Array[StringName]:
	var found: Array[StringName] = []
	var home: StringName = state.galaxy.home().id if state.galaxy != null else &""
	for world_id: StringName in state.worlds.statuses:
		if world_id == home:
			continue
		if state.worlds.status_of(world_id) != WorldsState.WorldStatus.UNKNOWN:
			found.append(world_id)
	found.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			var ta: int = RecordText.updated_tick(state, a)
			var tb: int = RecordText.updated_tick(state, b)
			return ta > tb if ta != tb else String(a) < String(b)
	)
	return found.slice(0, SHOWN)


## The five subjects of [param world_id].
static func subjects(state: GameState, world_id: StringName) -> Array[Subject]:
	var report: WorldReport = state.worlds.report_of(world_id)
	var found: Array[Subject] = []
	for id: StringName in SUBJECTS:
		var subject := Subject.new()
		subject.id = id
		subject.icon = SUBJECTS[id][0]
		subject.role = SUBJECTS[id][1]
		var facts: Array = RecordText.ROLE_FACTS[subject.role]
		subject.total = facts.size()
		for fact: WorldReport.Fact in facts:
			subject.known += 1 if WorldReportRules.is_known(report, fact) else 0
		found.append(subject)
	return found


## Money in $k the findings on [param world_id] would bring if reported now.
static func unreported_k(state: GameState, world_id: StringName) -> int:
	return ReportRules.total_k(ReportRules.due(state, world_id))


## The tab colour of [param world_id]'s classification.
static func class_color(state: GameState, world_id: StringName) -> Color:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null:
		return UNCLASSIFIED
	var level: int = RecordThreats.highest_known(state, world_id, facts)
	return UNCLASSIFIED if level < 0 else CLASS_COLORS[level]


## The hover line of [param subject]: "Water & biology: nothing known yet. Send a Medic."
static func hover(subject: Subject) -> String:
	var name: String = _tr("DESK_SUBJECT_" + String(subject.id).to_upper())
	var known: String = (
		_tr(&"DESK_SUBJECT_NONE")
		if subject.known == 0
		else _tr(&"DESK_SUBJECT_SOME").format({"known": subject.known, "total": subject.total})
	)
	var send: String = _tr(&"DESK_SUBJECT_SEND").format(
		{"role": PersonnelText.role_name(subject.role)}
	)
	return "%s: %s %s" % [name, known, send]


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
