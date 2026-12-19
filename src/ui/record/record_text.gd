class_name RecordText
extends RefCounted
## Shared words of the location record (M18-05 keeps only these; the folder's own words are in
## RecordFolderText): the record's title and status, the fact labels (FACT_KEYS), the Row and
## Section shapes the field notes use, and the Expedition history (one page per trip,
## TripPageText, with the Drone's flights and unanswered hails as one-line entries, newest
## first; M12-04). Pure: reads the state, changes nothing; translated with the TranslationServer
## so it stays static.
## Bible: docs/content/m18-simple-record.md section 3; location-record.md section 5

## Most entries (trip pages and one-line entries) the Expedition history lists.
const HISTORY_LIMIT: int = 12

const _F := WorldReport.Fact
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
	## Where and when it was learnt, for the hover; "" for none.
	var note: String = ""


## One section of the record: its title and rows.
class Section:
	extends RefCounted
	## Translated title.
	var title: String = ""
	## The rows, in order.
	var rows: Array[Row] = []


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


## The tick the record last changed: its latest report entry; -1 for none.
static func updated_tick(state: GameState, world_id: StringName) -> int:
	var latest: int = -1
	var report: WorldReport = state.worlds.report_of(world_id)
	for fact: WorldReport.Fact in report.entries:
		latest = maxi(latest, report.entries[fact].tick)
	return latest


static func _row(label_key: StringName, value: String) -> Row:
	var row := Row.new()
	row.label = _tr(label_key)
	row.value = value
	return row


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
