class_name TripPageText
extends RefCounted
## One trip's page in the location record's Expedition history, as record rows (M12-04,
## docs/content/location-record.md section 5): a heading row (date, team number, purpose, days
## and how it ended), then the team (leader first, with professions), each field day's event with
## its check and outcome, what each member added to the record, the injuries, and a line on the
## ground photos (shown in GroundPhotoStrip). Also the one-line entries of Drone flights and hails.
## Pure; translated with the TranslationServer so it stays static.
## Bible: docs/content/location-record.md section 5 (Expedition history)

## Log entries shown as one line in the history: Drone flights and losses, unanswered hails.
const ONE_LINE_KINDS: Array[StringName] = [&"drone", &"faction"]


## The rows of [param page] in [param state].
static func rows(page: TripPage, state: GameState) -> Array[RecordText.Row]:
	var result: Array[RecordText.Row] = [
		_row(CommandText.short_date(page.departed_tick), heading(page))
	]
	result.append(_row(_indent(&"RECORD_TRIP_TEAM"), team(page)))
	for index: int in page.days.size():
		var label: String = "  " + _tr(&"RECORD_TRIP_DAY").format({"n": index + 1})
		result.append(_row(label, day(page.days[index])))
	if not page.is_open():
		result.append(_row(_indent(&"RECORD_TRIP_ADDED"), added(page, state)))
		result.append(_row(_indent(&"RECORD_TRIP_INJURIES"), injuries(page)))
	result.append(_row(_indent(&"RECORD_TRIP_PHOTOS"), photos(page)))
	return result


## The ground photos of [param page]: "2 (one of the trip, one of a landmark), below" when
## the team brought them home, else "None yet".
static func photos(page: TripPage) -> String:
	if not page.has_photos():
		return _tr(&"RECORD_TRIP_PHOTOS_NONE")
	return _tr(&"RECORD_TRIP_PHOTOS_COUNT")


## "T-3 · Survey · 2 days · Came home" for [param page].
static func heading(page: TripPage) -> String:
	var parts: PackedStringArray = ["T-%d" % page.number, ExpeditionText.purpose_name(page.purpose)]
	var count: int = page.days.size()
	if count > 0:
		var key: StringName = &"RECORD_TRIP_ONE_DAY" if count == 1 else &"RECORD_TRIP_DAYS"
		parts.append(_tr(key).format({"n": count}))
	parts.append(_tr(StringName("RECORD_TRIP_OUTCOME_" + page.outcome.to_upper())))
	return " · ".join(parts)


## "Maj. Ruth Adair (leader, Soldier), Dr Ana Reis (Medic)".
static func team(page: TripPage) -> String:
	var names: PackedStringArray = []
	for index: int in page.people.size():
		var person: Dictionary = page.people[index]
		var role: String = PersonnelText.role_name(StringName(str(person.get("role", ""))))
		if index == 0:
			role = _tr(&"RECORD_TRIP_LEADER").format({"role": role})
		names.append("%s (%s)" % [str(person.get("name", "")), role])
	return ", ".join(names)


## A field day [param entry]: the event with its check's outcome, or a quiet day.
static func day(entry: Dictionary) -> String:
	var outcome: String = str(entry.get("outcome", ""))
	if outcome == TripPages.TURNED_BACK:
		return _tr(&"RECORD_TRIP_TURNED_BACK")
	if outcome == TripPages.QUIET or str(entry.get("event_id", "")).is_empty():
		return _tr(&"RECORD_TRIP_QUIET")
	var line: String = ExpeditionLogText.field_event_line(
		{"event_id": entry.get("event_id", ""), "outcome": outcome, "name": entry.get("roller")}
	)
	var check: StringName = &"RECORD_TRIP_PASSED" if outcome == "finding" else &"RECORD_TRIP_FAILED"
	return "%s (%s)" % [line, _tr(check)]


## What each member added: "Maj. Ruth Adair: Hostile, Landmarks; Dr Ana Reis: Water"; "Nothing
## new" when nobody added anything.
static func added(page: TripPage, _state: GameState) -> String:
	var parts: PackedStringArray = []
	for person: Dictionary in page.people:
		var person_id: String = str(person.get("id", ""))
		var saved: Variant = page.added.get(person_id, [])
		var names: Array = saved if saved is Array else []
		if names.is_empty():
			continue
		var fields: PackedStringArray = []
		for fact_name: Variant in names:
			var fact: int = WorldReport.FACT_NAMES.find(str(fact_name))
			var field: String = (
				"" if fact < 0 else BringsBackText.field_name(fact as WorldReport.Fact)
			)
			if not field.is_empty():
				fields.append(field)
		parts.append("%s: %s" % [str(person.get("name", "")), ", ".join(fields)])
	return "; ".join(parts) if not parts.is_empty() else _tr(&"RECORD_TRIP_NOTHING")


## The injuries: "Dr Ana Reis: light injury"; "None".
static func injuries(page: TripPage) -> String:
	var parts: PackedStringArray = []
	for person: Dictionary in page.people:
		var person_id: String = str(person.get("id", ""))
		if not page.injuries.has(person_id):
			continue
		var key: String = "RECORD_TRIP_INJURY_" + str(page.injuries[person_id]).to_upper()
		parts.append("%s: %s" % [str(person.get("name", "")), _tr(StringName(key))])
	return "; ".join(parts) if not parts.is_empty() else _tr(&"RECORD_TRIP_NO_INJURIES")


## True when [param entry] is a one-line history entry: a Drone flight or an unanswered hail.
static func is_one_line(entry: LogEntry) -> bool:
	if not entry.kind in ONE_LINE_KINDS:
		return false
	return entry.kind == &"drone" or str(entry.args.get("reason", "")) == "no_answer"


static func _row(label: String, value: String) -> RecordText.Row:
	var row := RecordText.Row.new()
	row.label = label
	row.value = value
	return row


static func _indent(key: StringName) -> String:
	return "  " + _tr(key)


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
