class_name LabText
extends RefCounted
## Text of the Lab station (interface-reference.md section 9): a tile's status line, the
## panel's GIVES lines and tiles, a bench's header and state, and discipline names and
## icons. Pure: reads the state, never changes it.
## Bible: docs/content/interface-reference.md section 9,
## docs/content/research-and-progression.md section 7

## What a tile's status line shows.
enum Status { DONE, RUNNING, QUEUED, NEW, OPEN, STRANDED, PAUSED }

## Icon of each discipline (tabs, tiles, benches).
const ICONS: Dictionary[StringName, StringName] = {
	&"engineering": &"base",
	&"science": &"lab",
	ResearchDef.PERMITS: &"report",
	&"xenotech": &"gear",
	&"office": &"office",
	&"xenobiology": &"specimen",
}
## Short field of the staff each discipline needs ("SCI.").
const FIELD_KEYS: Dictionary[StringName, StringName] = {
	&"engineering": &"LAB_FIELD_ENG",
	&"science": &"LAB_FIELD_SCI",
	&"xenotech": &"LAB_FIELD_SCI",
	&"office": &"LAB_FIELD_ANA",
	&"xenobiology": &"LAB_FIELD_MED",
}
## Most GIVES lines shown.
const MOST_GIVES: int = 3


## The status of [param def]'s tile in [param state].
static func status(state: GameState, def: ResearchDef) -> Status:
	var research: ResearchState = state.research
	if research.is_done(def.id):
		return Status.DONE
	if not ResearchRules.running_at(state, def.id).is_empty():
		return Status.RUNNING
	if not research.room_queuing(def.id).is_empty():
		return Status.QUEUED
	if not research.room_running(def.id).is_empty():
		return Status.STRANDED
	if research.is_paid(def.id) and not (def.is_permit() and research.paid[def.id] == 0):
		return Status.PAUSED
	if research.is_new(def.id):
		return Status.NEW
	return Status.OPEN


## The tile's status line: "DONE", "62% · 30 PTS/H", "QUEUED 1", "360 PTS · $300K" or
## "62% · STOPPED" when its building was demolished, or "62% · PAUSED" when it was set aside.
static func status_line(state: GameState, def: ResearchDef) -> String:
	match status(state, def):
		Status.DONE:
			return _tr(&"LAB_DONE")
		Status.RUNNING, Status.STRANDED:
			return running_line(state, def)
		Status.QUEUED:
			var room: StringName = state.research.room_queuing(def.id)
			var place: int = state.research.bench_of(room).queue.find(def.id) + 1
			return _tr(&"LAB_QUEUED").format({"n": place})
		Status.PAUSED:
			return "%d%% · %s" % [percent_done(state, def), _tr(&"LAB_PAUSED")]
	var tasks: String = task_count(state, def)
	if not tasks.is_empty():
		return _tr(&"LAB_TO_DO").format({"count": tasks})
	return "%s · %s" % [work_short(def), cost_short(def)]


## How much of [param def] is done, in whole percent: on its bench, or as it was set aside.
static func percent_done(state: GameState, def: ResearchDef) -> int:
	var room_id: StringName = state.research.room_running(def.id)
	if not room_id.is_empty():
		return floori(ResearchSpeed.progress(state, room_id) * 100.0)
	var ticks: int = state.research.paid.get(def.id, 0)
	return clampi(ticks * 100 / maxi(1, ResearchRules.total_ticks(def)), 0, 100)


## "62% · 30 PTS/H" for the running [param def] (a permit goes by the clock:
## "62% · 4H LEFT"), or why it stands still: "62% · STAFF RESTING"
## (LabPauseText.short) or "62% · STOPPED" (its building was demolished).
static func running_line(state: GameState, def: ResearchDef) -> String:
	var room_id: StringName = state.research.room_running(def.id)
	if room_id.is_empty():
		return ""
	var pct: int = floori(ResearchSpeed.progress(state, room_id) * 100.0)
	if not ResearchRules.stranded_at(state, def.id).is_empty():
		return "%d%% · %s" % [pct, _tr(&"LAB_STOPPED")]
	if room_id == ResearchRules.PERMIT_DESK:
		return "%d%% · %s" % [pct, _time_left(ResearchSpeed.permit_ticks_left(state))]
	var room: RoomState = state.base.find_room(room_id)
	var paused: String = LabPauseText.short(ResearchPause.of_bench(state, room_id))
	if not paused.is_empty():
		return "%d%% · %s" % [pct, paused]
	return "%d%% · %s" % [pct, rate_short(ResearchSpeed.points_per_hour(state, room))]


static func _time_left(ticks: int) -> String:
	return _tr(&"LAB_LEFT").format({"time": ResearchText.duration(ticks)})


## Why nobody can work in the standing [param room]: "no power" while it is off, "damaged"
## until it is repaired, else "".
static func off_reason(state: GameState, room: RoomState) -> String:
	if room.damaged:
		return _tr(&"LAB_DAMAGED")
	var def: RoomDef = state.room_defs.get(room.def_id)
	return "" if PowerRules.is_running(room, def) else _tr(&"LAB_NO_POWER")


## The work [param def] takes: "360 pts", or "6H" for a permit, which goes by the clock.
static func work_short(def: ResearchDef) -> String:
	if def.is_permit():
		return hours_short(def.hours)
	return _tr(&"RESEARCH_POINTS").format({"n": ResearchRules.total_ticks(def)})


## "30 pts/h" for [param points] research points an hour.
static func rate_short(points: int) -> String:
	return _tr(&"RESEARCH_RATE").format({"n": points})


## "4H", "1D" or "2D 6H" for [param hours] (the listed time).
static func hours_short(hours: int) -> String:
	var days: int = hours / 24
	var rest: int = hours % 24
	if days == 0:
		return "%dH" % rest
	if rest == 0:
		return "%dD" % days
	return "%dD %dH" % [days, rest]


## "$300K" or "$1.2M" for [param amount_k] thousand dollars.
static func money_short(amount_k: int) -> String:
	return BaseTableSetup.short_money(amount_k).to_upper()


## What [param def] costs: "$300K", or "Free" for a permit.
static func cost_short(def: ResearchDef) -> String:
	return _tr(&"LAB_FREE") if def.is_permit() else money_short(def.cost_k)


## "SCIENCE · TIER 3"; a permit has no tier.
static func discipline_line(def: ResearchDef) -> String:
	if def.is_permit():
		return discipline_name(def.discipline).to_upper()
	var tier: String = _tr(&"LAB_TIER").format({"n": def.tier})
	return "%s · %s" % [discipline_name(def.discipline).to_upper(), tier]


## The translated name of [param discipline].
static func discipline_name(discipline: StringName) -> String:
	return _tr(StringName("LAB_DISCIPLINE_" + String(discipline).to_upper()))


## The icon of [param discipline].
static func icon_of(discipline: StringName) -> StringName:
	return ICONS.get(discipline, &"lab")


## What [param def] gives, one short line each (its line split at sentences and "; ").
static func gives(def: ResearchDef) -> Array[String]:
	var found: Array[String] = []
	var text: String = _tr(def.line_key).replace("; ", ". ")
	for part: String in text.split(". ", false):
		var line: String = part.strip_edges().trim_suffix(".")
		if not line.is_empty() and found.size() < MOST_GIVES:
			found.append(line[0].to_upper() + line.substr(1))
	return found


## What [param def] asks the player to do before it can start, that is not done in [param state]:
## "See 2 wormholes collapse", or "" when nothing is left to do.
static func task(state: GameState, def: ResearchDef) -> String:
	return "" if _open_task(state, def) == null else StoryText.reason(_open_task(state, def))


## How far that task is: "1/2", or "" when nothing is left to do.
static func task_count(state: GameState, def: ResearchDef) -> String:
	var open: FieldTaskCondition = _open_task(state, def)
	if open == null:
		return ""
	return "%d/%d" % [FieldTasks.count(state, open.task), open.amount]


static func _open_task(state: GameState, def: ResearchDef) -> FieldTaskCondition:
	if state.research.is_done(def.id):
		return null
	return ResearchRules.first_failing(state, def) as FieldTaskCondition


## The panel's tiles of [param def]: [icon, text] for work, cost, staff, and pieces or
## specimens when it spends them; a permit takes time instead of work, and needs no staff.
static func needs_tiles(def: ResearchDef) -> Array[Array]:
	var tiles: Array[Array] = [
		[&"clock" if def.is_permit() else &"lab", work_short(def)],
		[&"funds", cost_short(def)],
	]
	if not def.is_permit():
		tiles.append([&"people", "1 " + field(def.discipline)])
	if def.piece_count > 0:
		tiles.append([&"crate", _tr(&"LAB_PIECES").format({"n": def.piece_count})])
	if def.specimen_count > 0:
		tiles.append([&"specimen", _tr(&"LAB_SPECIMENS").format({"n": def.specimen_count})])
	return tiles


## "SCI." for [param discipline]'s staff field.
static func field(discipline: StringName) -> String:
	var key: StringName = FIELD_KEYS.get(discipline, &"LAB_FIELD_SCI")
	return _tr(key)


## The bench's header right: "2/4 SCI." (staff of its field present / slots), or "NO POWER"
## while the building is off ("DAMAGED" until repaired).
static func staff_line(state: GameState, room: RoomState) -> String:
	var def: RoomDef = state.room_defs.get(room.def_id)
	if def == null:
		return ""
	var stopped: String = off_reason(state, room)
	if not stopped.is_empty():
		return stopped.to_upper()
	var present: int = 0
	for person: PersonState in StaffRules.working(state, room):
		if person.role == def.staff_role:
			present += 1
	return "%d/%d %s" % [present, def.staff_slots, field(def.research_discipline)]


## The bench's name: "RESEARCH LAB", "RESEARCH LAB 2" for the second of its kind.
static func bench_name(state: GameState, room: RoomState) -> String:
	var def: RoomDef = state.room_defs.get(room.def_id)
	var name: String = String(room.def_id) if def == null else _tr(def.name_key)
	var number: int = 0
	for other: RoomState in state.base.rooms:
		if other.def_id == room.def_id:
			number += 1
		if other == room:
			break
	return name if number <= 1 else "%s %d" % [name, number]


## Why START or ADD TO QUEUE refused, in plain words.
static func refusal(result: CommandResult, state: GameState) -> String:
	match result.error_code:
		&"bench_busy":
			return _tr(&"LAB_ERR_BENCH_BUSY")
		&"needs_building", &"wrong_building":
			return _needs_building(state, StringName(result.detail))
		&"queue_full":
			return _tr(&"LAB_ERR_QUEUE_FULL")
		&"already_queued":
			return _tr(&"LAB_ERR_QUEUED")
		&"needs_pieces":
			return _tr(&"LAB_ERR_PIECES")
		&"needs_specimens":
			return _tr(&"LAB_ERR_SPECIMENS")
	return ResearchText.refusal(result, state)


## "Needs a Workshop." for the building that researches [param discipline].
static func _needs_building(state: GameState, discipline: StringName) -> String:
	for def: RoomDef in state.room_defs.values():
		if def.research_discipline == discipline:
			return _tr(&"LAB_ERR_NEEDS_BUILDING").format({"building": _tr(def.name_key)})
	return _tr(&"RESEARCH_ERR_OTHER")


static func _tr(key: StringName) -> String:
	return TranslationServer.translate(key)
