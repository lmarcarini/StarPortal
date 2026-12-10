class_name RecordText
extends RefCounted
## The location record as text, section by section: Overview, Environment, Threat assessment,
## Discoveries (with "none found" for the inhabitants once a Contact trip has confirmed it, the one
## mention of people before any are found), Civilisation (only once people have been found on any
## world), Resources and strategic value, and Expedition history (one page per trip, TripPageText,
## with the Drone's flights and unanswered hails as one-line entries, newest first; M12-04). Each
## row is a label, the value as the base knows it (RecordValues, RecordThreats) and its knowledge
## and source ("Estimated · Drone 2 Jan"); a Confirmed threat adds its reasons. Values are read only
## through the report's confidences, so the record never shows more than the base knows. Pure: reads
## the state, changes nothing; translated with the TranslationServer so it stays static.
## Bible: docs/content/location-record.md section 2 (principles) and section 5 (the record)

## Most entries (trip pages and one-line entries) the Expedition history lists.
const HISTORY_LIMIT: int = 12

const _F := WorldReport.Fact
## Facts of each section, in order.
const ENVIRONMENT_FACTS: Array[WorldReport.Fact] = [
	_F.CLIMATE,
	_F.TERRAIN,
	_F.WEATHER,
	_F.ATMOSPHERE,
	_F.TEMPERATURE,
	_F.TEMPERATURE_EXTREMES,
	_F.GRAVITY,
	_F.RADIATION,
	_F.BIOHAZARD,
	_F.WATER,
	_F.DAY_LENGTH,
]
const DISCOVERY_FACTS: Array[WorldReport.Fact] = [
	_F.PLANTS, _F.ANIMALS, _F.LANDMARKS, _F.TARGETS, _F.INSCRIPTIONS, _F.STRUCTURES
]
const RESOURCE_FACTS: Array[WorldReport.Fact] = [
	_F.MINERALS, _F.WORKABLE, _F.RARE_MATERIAL, _F.BIOLOGICAL_RESOURCES, _F.ENERGY_POTENTIAL
]
## Label keys of the record's fields.
const FACT_KEYS: Dictionary = {
	_F.LOCATION_TYPE: &"RECORD_FACT_LOCATION_TYPE",
	_F.STAR_SYSTEM: &"RECORD_FACT_STAR_SYSTEM",
	_F.CLIMATE: &"RECORD_FACT_CLIMATE",
	_F.TERRAIN: &"RECORD_FACT_TERRAIN",
	_F.WEATHER: &"RECORD_FACT_WEATHER",
	_F.ATMOSPHERE: &"RECORD_FACT_ATMOSPHERE",
	_F.TEMPERATURE: &"RECORD_FACT_TEMPERATURE",
	_F.TEMPERATURE_EXTREMES: &"RECORD_FACT_TEMPERATURE_EXTREMES",
	_F.GRAVITY: &"RECORD_FACT_GRAVITY",
	_F.RADIATION: &"RECORD_FACT_RADIATION",
	_F.BIOHAZARD: &"RECORD_FACT_BIOHAZARD",
	_F.WATER: &"RECORD_FACT_WATER",
	_F.DAY_LENGTH: &"RECORD_FACT_DAY_LENGTH",
	_F.RING_SITE: &"RECORD_FACT_RING_SITE",
	_F.PLANTS: &"RECORD_FACT_PLANTS",
	_F.ANIMALS: &"RECORD_FACT_ANIMALS",
	_F.LANDMARKS: &"RECORD_FACT_LANDMARKS",
	_F.TARGETS: &"RECORD_FACT_RETRIEVABLES",
	_F.INSCRIPTIONS: &"RECORD_FACT_INSCRIPTIONS",
	_F.STRUCTURES: &"RECORD_FACT_HISTORICAL",
	_F.INHABITANTS: &"RECORD_FACT_INHABITANTS",
	_F.MINERALS: &"RECORD_FACT_MINERALS",
	_F.WORKABLE: &"RECORD_FACT_WORKABLE",
	_F.RARE_MATERIAL: &"RECORD_FACT_RARE_MATERIAL",
	_F.BIOLOGICAL_RESOURCES: &"RECORD_FACT_BIOLOGICAL_RESOURCES",
	_F.ENERGY_POTENTIAL: &"RECORD_FACT_ENERGY_POTENTIAL",
}


## One line of the record.
class Row:
	extends RefCounted
	## The field's name.
	var label: String = ""
	## The value as the base knows it.
	var value: String = ""
	## Knowledge and source ("Estimated · Drone 2 Jan"); "" while Unknown.
	var note: String = ""
	## The reasons of a Confirmed threat; "" otherwise.
	var reasons: String = ""
	## An address shown as drawn glyphs in place of [member value]; null for a text row.
	var address: GateAddress = null


## One section of the record: its title and rows.
class Section:
	extends RefCounted
	## Translated title.
	var title: String = ""
	## The rows, in order.
	var rows: Array[Row] = []


## The record of [param world_id] section by section; empty when the galaxy does not hold it.
static func sections(state: GameState, world_id: StringName) -> Array[Section]:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null:
		return []
	var result: Array[Section] = [
		_section(&"RECORD_SECTION_OVERVIEW", overview_rows(state, world_id, facts)),
		_facts_section(&"RECORD_SECTION_ENVIRONMENT", state, world_id, ENVIRONMENT_FACTS),
		_section(&"RECORD_SECTION_THREATS", threat_rows(state, world_id, facts)),
		_facts_section(&"RECORD_SECTION_DISCOVERIES", state, world_id, DISCOVERY_FACTS),
	]
	result[3].rows.append_array(RecordLore.rows(state, world_id))
	var inhabitants_known: bool = WorldReportRules.is_known(
		state.worlds.report_of(world_id), _F.INHABITANTS
	)
	if not people_found(state) and inhabitants_known:
		result[3].rows.append(fact_row(state, world_id, facts, _F.INHABITANTS))
	if people_found(state):
		result.append(_section(&"RECORD_SECTION_CIVILISATION", _civilisation(state, world_id)))
	result.append(_facts_section(&"RECORD_SECTION_RESOURCES", state, world_id, RESOURCE_FACTS))
	result.append(_section(&"RECORD_SECTION_HISTORY", history_rows(state, world_id)))
	return result


## The record's title: the player's name for [param world_id], else "Unnamed location".
static func title(state: GameState, world_id: StringName) -> String:
	var name: String = state.worlds.name_of(world_id)
	return name if not name.is_empty() else _tr(WorldNames.DEFAULT_KEY)


## The record status of [param world_id] ("Preliminary", "Imaged", ... "Surveyed").
static func status(state: GameState, world_id: StringName) -> String:
	var record: WorldsState.RecordStatus = WorldsState.record_status_for(
		state.worlds.status_of(world_id)
	)
	return _tr(WorldsState.RECORD_STATUS_KEYS[record])


## True once people have been found on any world (a world Contacted): the Civilisation section
## and the Inhabitants threat show from then on.
static func people_found(state: GameState) -> bool:
	return state.worlds.people_found()


## Overview: address, location type, star system, discovery date, classification, record status
## and last update.
static func overview_rows(state: GameState, world_id: StringName, facts: WorldFacts) -> Array[Row]:
	var address: GateAddress = WorldReportText.address_of(world_id, state)
	var address_row: Row = _row(&"RECORD_FACT_ADDRESS", RecordValues.UNKNOWN_TEXT)
	if address != null:
		address_row.value = ""
		address_row.address = address
	var rows: Array[Row] = [address_row]
	rows.append(fact_row(state, world_id, facts, _F.LOCATION_TYPE))
	rows.append(fact_row(state, world_id, facts, _F.STAR_SYSTEM))
	rows.append(fact_row(state, world_id, facts, _F.RING_SITE))
	rows.append(_row(&"RECORD_FACT_DISCOVERED", _date_or_unknown(discovered_tick(state, world_id))))
	rows.append(
		_row(&"RECORD_FACT_CLASSIFICATION", RecordThreats.classification(state, world_id, facts))
	)
	rows.append(_row(&"RECORD_FACT_STATUS", status(state, world_id)))
	rows.append(_row(&"RECORD_FACT_UPDATED", _date_or_unknown(updated_tick(state, world_id))))
	return rows


## Threat assessment: each category the record lists, with its knowledge and reasons.
static func threat_rows(state: GameState, world_id: StringName, facts: WorldFacts) -> Array[Row]:
	var report: WorldReport = state.worlds.report_of(world_id)
	var rows: Array[Row] = []
	for category: ThreatRules.Category in RecordThreats.categories(people_found(state)):
		var row := Row.new()
		row.label = _tr(ThreatRules.category_key(category))
		row.value = RecordThreats.shown_level(state, world_id, facts, category)
		row.note = note(report.entry_of(WorldProgress.category_fact(category)))
		row.reasons = RecordThreats.reasons(state, world_id, facts, category)
		rows.append(row)
	return rows


## The row of [param fact] of [param world_id].
static func fact_row(
	state: GameState, world_id: StringName, facts: WorldFacts, fact: WorldReport.Fact
) -> Row:
	var report: WorldReport = state.worlds.report_of(world_id)
	var row := Row.new()
	var label_key: StringName = FACT_KEYS[fact]
	row.label = _tr(label_key)
	row.note = note(report.entry_of(fact))
	if fact == _F.TARGETS:
		row.value = RecordValues.UNKNOWN_TEXT
		if WorldReportRules.is_known(report, fact):
			row.value = WorldReportText.targets(facts, report)
		return row
	var from_photo: bool = DroneFlightEffects.PHOTO_FACTS.has(fact)
	row.value = RecordValues.shown(facts, fact, report.confidence_of(fact), from_photo)
	return row


## Expedition history of [param world_id], newest first, at most HISTORY_LIMIT entries: each
## trip's page (TripPageText) and the Drone's flights and unanswered hails as one-line entries
## from the Log; one "Nothing yet" row when there are none.
static func history_rows(state: GameState, world_id: StringName) -> Array[Row]:
	var items: Array[Array] = []
	for page: TripPage in TripPages.of_world(state, world_id):
		items.append([page.departed_tick, page])
	for entry: LogEntry in state.operations_log.entries:
		if entry.world_id == world_id and TripPageText.is_one_line(entry):
			items.append([entry.tick, entry])
	items.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var rows: Array[Row] = []
	for item: Array in items.slice(0, HISTORY_LIMIT):
		if item[1] is TripPage:
			var page: TripPage = item[1]
			rows.append_array(TripPageText.rows(page, state))
			continue
		var entry: LogEntry = item[1]
		var row := Row.new()
		row.label = CommandText.short_date(entry.tick)
		row.value = ArchiveLogRow.line_for(entry, state)
		rows.append(row)
	if rows.is_empty():
		rows.append(_row(&"RECORD_HISTORY_EMPTY", ""))
	return rows


## "Estimated · Drone 2 Jan" for [param entry]; "" for none (Unknown).
static func note(entry: WorldReport.Entry) -> String:
	if entry == null:
		return ""
	return (
		_tr(&"RECORD_NOTE")
		. format(
			{
				"knowledge": _tr(WorldReport.CONFIDENCE_KEYS[entry.confidence]),
				"source": WorldReportText.source(entry),
			}
		)
	)


## The tick of the first Log line about [param world_id] (its first dial); -1 for none.
static func discovered_tick(state: GameState, world_id: StringName) -> int:
	for entry: LogEntry in state.operations_log.entries:
		if entry.world_id == world_id:
			return entry.tick
	return -1


## The tick the record last changed: its latest report entry; -1 for none.
static func updated_tick(state: GameState, world_id: StringName) -> int:
	var latest: int = -1
	var report: WorldReport = state.worlds.report_of(world_id)
	for fact: WorldReport.Fact in report.entries:
		latest = maxi(latest, report.entries[fact].tick)
	return latest


static func _civilisation(state: GameState, world_id: StringName) -> Array[Row]:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	var rows: Array[Row] = [fact_row(state, world_id, facts, _F.INHABITANTS)]
	var held: Dictionary = WorldReportText.held_by(world_id, state)
	var held_name: String = held["name"]
	rows.append(_row(&"RECORD_FACT_HELD_BY", held_name if held_name != "" else "—"))
	return rows


static func _facts_section(
	title_key: StringName, state: GameState, world_id: StringName, facts_list: Array
) -> Section:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	var rows: Array[Row] = []
	for fact: WorldReport.Fact in facts_list:
		rows.append(fact_row(state, world_id, facts, fact))
	return _section(title_key, rows)


static func _section(title_key: StringName, rows: Array[Row]) -> Section:
	var section := Section.new()
	section.title = _tr(title_key)
	section.rows = rows
	return section


static func _row(label_key: StringName, value: String) -> Row:
	var row := Row.new()
	row.label = _tr(label_key)
	row.value = value
	return row


static func _date_or_unknown(tick: int) -> String:
	return RecordValues.UNKNOWN_TEXT if tick < 0 else CommandText.short_date(tick)


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
