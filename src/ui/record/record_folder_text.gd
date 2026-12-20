class_name RecordFolderText
extends RefCounted
## The words of a location's folder (docs/content/m18-simple-record.md section 3): the objective
## block (Biome, Temperature, Atmosphere, the one threat level, the status line), the points of
## interest, and the field notes (every other fact on file, grouped by study subject, then the
## environment, lore, civilisation and the expedition history). A fact is shown only once on file
## (WorldReportRules.is_on_file): no knowledge steps, no estimates. Never the world's authored name
## or designation: the player's name, else "Unnamed location", and the address code. Pure; reads
## the state; translated with the TranslationServer so it stays static.
## Bible: docs/content/m18-simple-record.md section 3

const _F := WorldReport.Fact
## Biome names, indexed by WorldDef.Biome.
const BIOME_KEYS: Array[StringName] = [
	&"RECORD_BIOME_BARREN",
	&"RECORD_BIOME_ICE",
	&"RECORD_BIOME_DESERT",
	&"RECORD_BIOME_STEPPE",
	&"RECORD_BIOME_FOREST",
]
## The facts of the field notes' Environment group.
const ENVIRONMENT: Array[WorldReport.Fact] = [
	_F.LOCATION_TYPE,
	_F.STAR_SYSTEM,
	_F.WEATHER,
	_F.TEMPERATURE_EXTREMES,
	_F.GRAVITY,
	_F.RADIATION,
	_F.DAY_LENGTH,
	_F.BIOHAZARD,
]
## Facts listed as points of interest when on file and present.
const POINTS: Array[WorldReport.Fact] = [_F.LANDMARKS, _F.STRUCTURES, _F.WATER]


## The biome of [param world_id], "—" until the Drone has flown (the CLIMATE fact).
static func biome(state: GameState, world_id: StringName) -> String:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null or not _on_file(state, world_id, _F.CLIMATE):
		return RecordValues.UNKNOWN_TEXT
	return _tr(BIOME_KEYS[clampi(facts.biome, 0, BIOME_KEYS.size() - 1)])


## The value of [param fact] (TEMPERATURE or ATMOSPHERE) of [param world_id], "—" until on file.
static func value(state: GameState, world_id: StringName, fact: WorldReport.Fact) -> String:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null or not _on_file(state, world_id, fact):
		return RecordValues.UNKNOWN_TEXT
	return RecordValues.true_value(facts, fact)


## The one threat level of [param world_id] (ThreatRules.Level) once a Survey has learnt it; -1
## before.
static func threat_level(state: GameState, world_id: StringName) -> int:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null or not _on_file(state, world_id, _F.THREAT):
		return -1
	return ThreatRules.highest_level(facts)


## The threat stamp's words: the level ("MODERATE") or "NOT SURVEYED".
static func threat_text(level: int) -> String:
	if level < 0:
		return _tr(&"RECORD_NOT_SURVEYED")
	return _tr(ThreatRules.level_key(level as ThreatRules.Level)).to_upper()


## The status line: "SURVEYED · 2 TRIPS", "IMAGED".
static func status_line(state: GameState, world_id: StringName) -> String:
	var status: String = RecordText.status(state, world_id).to_upper()
	var trips: int = TripPages.of_world(state, world_id).size()
	if trips == 0:
		return status
	return _tr(&"RECORD_STATUS_TRIPS").format({"status": status, "trips": trips})


## The points of interest of [param world_id]: landmarks, structures and water on file and
## present, and each recoverable object known; empty before any.
static func points_of_interest(state: GameState, world_id: StringName) -> PackedStringArray:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	var points: PackedStringArray = []
	if facts == null:
		return points
	for fact: WorldReport.Fact in POINTS:
		if _on_file(state, world_id, fact) and ReportRules.is_present(facts, fact):
			points.append(_line(fact, RecordValues.true_value(facts, fact)))
	var report: WorldReport = state.worlds.report_of(world_id)
	for target: WorldTarget in WorldReportRules.shown_targets(facts, report):
		points.append(_tr(target.name_key) if not target.name_key.is_empty() else String(target.id))
	return points


## The field notes of [param world_id], group by group; groups with nothing on file are left out,
## and the Expedition history is always there.
static func notes(state: GameState, world_id: StringName) -> Array[RecordText.Section]:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	var sections: Array[RecordText.Section] = []
	if facts == null:
		return sections
	for subject: StudySubjects.Subject in StudySubjects.all():
		if subject == StudySubjects.Subject.THREATS:
			continue
		var facts_of: Array[WorldReport.Fact] = []
		facts_of.assign(StudySubjects.FACTS[subject])
		var title: String = _tr(StudySubjects.caption_key(subject)).capitalize()
		_add(sections, title, _fact_rows(state, world_id, facts, facts_of))
	_add(
		sections, _tr(&"RECORD_NOTES_ENVIRONMENT"), _fact_rows(state, world_id, facts, ENVIRONMENT)
	)
	_add(sections, _tr(&"RECORD_NOTES_LORE"), RecordLore.rows(state, world_id))
	if RecordText.people_found(state):
		var people: Array[WorldReport.Fact] = [_F.INHABITANTS]
		_add(
			sections,
			_tr(&"RECORD_SECTION_CIVILISATION"),
			_fact_rows(state, world_id, facts, people)
		)
	var history := RecordText.Section.new()
	history.title = _tr(&"RECORD_SECTION_HISTORY")
	history.rows = RecordText.history_rows(state, world_id)
	sections.append(history)
	return sections


static func _fact_rows(
	state: GameState, world_id: StringName, facts: WorldFacts, list: Array[WorldReport.Fact]
) -> Array[RecordText.Row]:
	var rows: Array[RecordText.Row] = []
	var report: WorldReport = state.worlds.report_of(world_id)
	for fact: WorldReport.Fact in list:
		if not WorldReportRules.is_on_file(report, fact):
			continue
		var row := RecordText.Row.new()
		row.label = _fact_name(fact)
		row.note = WorldReportText.source(report.entry_of(fact))
		row.value = (
			WorldReportText.targets(facts, report)
			if fact == _F.TARGETS
			else RecordValues.true_value(facts, fact)
		)
		rows.append(row)
	return rows


static func _add(sections: Array[RecordText.Section], title: String, rows: Array) -> void:
	if rows.is_empty():
		return
	var section := RecordText.Section.new()
	section.title = title
	section.rows.assign(rows)
	sections.append(section)


static func _line(fact: WorldReport.Fact, text: String) -> String:
	return "%s: %s" % [_fact_name(fact), text]


static func _fact_name(fact: WorldReport.Fact) -> String:
	var key: StringName = RecordText.FACT_KEYS[fact]
	return _tr(key)


static func _on_file(state: GameState, world_id: StringName, fact: WorldReport.Fact) -> bool:
	return WorldReportRules.is_on_file(state.worlds.report_of(world_id), fact)


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
