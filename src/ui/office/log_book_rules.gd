class_name LogBookRules
extends RefCounted
## What the Log book on the Office desk shows (M19-05): the divider groups and which entry kinds
## each holds, the entries a group and a search show (newest first), the day each falls on, the
## location named in an entry's line, and the key at the right of an entry (REPORT on a team's
## return, READ on a received document, PHOTO on a Drone flight that landed). Pure reads.
## Bible: docs/content/m19-factions-and-log.md section 4

## The divider tabs, left to right.
const GROUPS: Array[StringName] = [
	&"all", &"gate", &"teams", &"base", &"people", &"factions", &"papers"
]
## Entry kinds of each group but &"all".
const KINDS: Dictionary[StringName, Array] = {
	&"gate": [&"dial", &"lock", &"close", &"console", &"horizon", &"drone"],
	&"teams": [&"expedition"],
	&"base": [&"power", &"research", &"incursion"],
	&"people": [&"staff"],
	&"factions": [&"faction", &"committee"],
	&"papers": [&"document"],
}
## The tab colour of each group.
const COLOURS: Dictionary[StringName, Color] = {
	&"all": Color8(120, 110, 90),
	&"gate": Color8(40, 80, 160),
	&"teams": Color8(40, 120, 60),
	&"base": Color8(150, 96, 40),
	&"people": Color8(96, 92, 84),
	&"factions": Color8(120, 64, 150),
	&"papers": Color8(30, 34, 60),
}
## The icon of each group (RefIcons ids).
const ICONS: Dictionary[StringName, StringName] = {
	&"all": &"list",
	&"gate": &"gate",
	&"teams": &"team",
	&"base": &"base",
	&"people": &"person",
	&"factions": &"hail",
	&"papers": &"list",
}
## The open keys.
const OPEN_NONE: StringName = &""
const OPEN_REPORT: StringName = &"report"
const OPEN_READ: StringName = &"read"
const OPEN_PHOTO: StringName = &"photo"

const _SECONDS_PER_DAY: int = 86400


## The group of an entry of [param kind] (&"" for an unknown kind).
static func group_of(kind: StringName) -> StringName:
	for group: StringName in KINDS:
		if KINDS[group].has(kind):
			return group
	return &""


## True when [param entry] belongs in [param group].
static func in_group(entry: LogEntry, group: StringName) -> bool:
	return group == &"all" or group_of(entry.kind) == group


## How many entries of [param state]'s log each group holds, without what a team away has yet to
## tell (TeamHealth.is_untold; it shows once the team is home).
static func counts(state: GameState) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for group: StringName in GROUPS:
		out[group] = 0
	for entry: LogEntry in state.operations_log.entries:
		if TeamHealth.is_untold(state, entry):
			continue
		out[&"all"] += 1
		var group: StringName = group_of(entry.kind)
		if out.has(group):
			out[group] += 1
	return out


## The entries of [param group] whose lower-case search text (from [param search_texts], keyed
## by entry) holds [param query], newest first. [param search_texts] may be partly filled; the
## missing texts are worded on demand and kept in it.
static func entries(
	state: GameState, group: StringName, query: String, search_texts: Dictionary
) -> Array[LogEntry]:
	var out: Array[LogEntry] = []
	var needle: String = query.strip_edges().to_lower()
	var all: Array[LogEntry] = state.operations_log.entries
	for index: int in range(all.size() - 1, -1, -1):
		var entry: LogEntry = all[index]
		if not in_group(entry, group) or TeamHealth.is_untold(state, entry):
			continue
		if not needle.is_empty():
			if not search_texts.has(entry):
				search_texts[entry] = LogLineText.search_text(entry, state).to_lower()
			var text: String = search_texts[entry]
			if not text.contains(needle):
				continue
		out.append(entry)
	return out


## The day number of [param tick] (0 on the campaign's first day).
static func day_of(tick: int) -> int:
	return TimeMath.day_index(tick)


## The heading of day [param day]: "FRIDAY 09 JANUARY 2026".
static func day_heading(day: int) -> String:
	var unix: int = TimeMath.CAMPAIGN_START_UNIX + day * _SECONDS_PER_DAY
	var date: Dictionary = Time.get_datetime_dict_from_unix_time(unix)
	var weekday: String = _tr(StringName("LOG_BOOK_WEEKDAY_%d" % date["weekday"]))
	var month: String = _tr(StringName("LOG_BOOK_MONTH_%d" % date["month"]))
	return ("%s %02d %s %d" % [weekday, date["day"], month, date["year"]]).to_upper()


## The time of [param tick]: "14:20".
static func time_of(tick: int) -> String:
	var date: Dictionary = TimeMath.date_of(tick)
	return "%02d:%02d" % [date["hour"], date["minute"]]


## The key at the right of [param entry]: [constant OPEN_REPORT] on a team's return,
## [constant OPEN_READ] on a document the Archive holds, [constant OPEN_PHOTO] on a Drone flight
## that landed, else [constant OPEN_NONE].
static func open_key(entry: LogEntry, state: GameState) -> StringName:
	if DebriefRules.is_return_entry(entry):
		return OPEN_REPORT
	if entry.kind == &"document":
		var id: StringName = StringName(str(entry.args.get("document_id", "")))
		return OPEN_READ if state.archive.has_document(id) else OPEN_NONE
	if entry.kind == &"drone" and entry.args.get("result", "") == "ok":
		return OPEN_PHOTO if not entry.world_id.is_empty() else OPEN_NONE
	return OPEN_NONE


## The location linked in [param entry]'s line: its world when the line names it, else &"".
static func link_of(entry: LogEntry, state: GameState, line: String) -> StringName:
	if entry.world_id.is_empty() or _is_home(entry.world_id, state):
		return &""
	return entry.world_id if line.contains(LocationName.of(entry.world_id, state)) else &""


## [param line] cut round the name of [param world_id]: [before, name, after], the name being
## the location's given name, or "Unnamed location" when it has none (its code is drawn
## beside it in a box). [line, "", ""] when the line does not name it.
static func split_line(line: String, world_id: StringName, state: GameState) -> PackedStringArray:
	if world_id.is_empty():
		return [line, "", ""]
	var full: String = LocationName.of(world_id, state)
	var at: int = line.find(full)
	if at < 0:
		return [line, "", ""]
	var name: String = LocationName.given_name(world_id, state)
	if name.is_empty():
		name = _tr(WorldNames.DEFAULT_KEY)
	return [line.substr(0, at), name, line.substr(at + full.length())]


static func _is_home(world_id: StringName, state: GameState) -> bool:
	return (
		state.galaxy != null and state.galaxy.home() != null and state.galaxy.home().id == world_id
	)


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
