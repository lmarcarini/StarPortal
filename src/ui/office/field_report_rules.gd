class_name FieldReportRules
extends RefCounted
## What the Office desk's field reports show, read from the state (pure; owner, 2026-12-16;
## M18-05): the most recently changed known worlds, each world's tab colour (its one threat level
## once a Survey learnt it), the money its findings would bring if reported now, and its six study
## subjects (StudySubjects), each lit once on file.
## Bible: docs/content/interface-reference.md section 10 (the Office desk),
## docs/content/m18-simple-record.md section 4 (study subjects)

## Folders on the desk at most; every record stays in the Worlds drawer.
const SHOWN: int = 3
## Tab colours by threat level (ThreatRules.Level; None and Low are green).
const CLASS_COLORS: Array[Color] = [
	Color8(86, 150, 84), Color8(86, 150, 84), Color8(214, 150, 46), Color8(186, 58, 40)
]
## Tab colour before a Survey.
const UNCLASSIFIED: Color = Color8(150, 146, 132)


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


## Whether each study subject of [param world_id] is on file, in StudySubjects order.
static func on_file(state: GameState, world_id: StringName) -> Array[bool]:
	var report: WorldReport = state.worlds.report_of(world_id)
	var found: Array[bool] = []
	for subject: StudySubjects.Subject in StudySubjects.all():
		found.append(StudySubjects.on_file(report, subject))
	return found


## Money in $k the findings on [param world_id] would bring if reported now.
static func unreported_k(state: GameState, world_id: StringName) -> int:
	return ReportRules.total_k(ReportRules.due(state, world_id))


## The tab colour of [param world_id]'s threat level, grey before a Survey.
static func class_color(state: GameState, world_id: StringName) -> Color:
	var level: int = RecordFolderText.threat_level(state, world_id)
	return UNCLASSIFIED if level < 0 else CLASS_COLORS[level]
