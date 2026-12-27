class_name RoomCardText
extends RefCounted
## The room panel's words and numbers (pure): what the room is doing and how far
## ("STUDY THE LOOM", 0.62), its power ("ON · 5 MW", "OFF", "+30 MW"), the staff line
## ("STAFF 2/4 · 40 PTS/H") and the people in it.
## Bible: docs/content/interface-reference.md section 8 (room_panel)


## What [param room] is doing and its progress (0 to 1, or -1 for none).
static func work(state: GameState, room: RoomState, def: RoomDef) -> Array:
	if not room.is_built() or room.is_demolishing():
		var site: SiteProgress = SiteProgress.of_room(state, room)
		return [ProgressText.status(site).to_upper(), site.fraction]
	var bench: ResearchBench = state.research.bench_of(room.id)
	if not def.research_discipline.is_empty() and bench != null and bench.is_running():
		var project: ResearchDef = state.research_defs.get(bench.active)
		var name: String = "" if project == null else _tr(project.name_key)
		return [name.to_upper(), ResearchSpeed.progress(state, room.id)]
	return ["", -1.0]


## "ON · 5 MW", "OFF · 5 MW", "+30 MW" or "" for [param room] of [param def] in [param state]
## (a bank shows its charge rate).
static func power(state: GameState, room: RoomState, def: RoomDef) -> String:
	if def.power_output_mw > 0.0:
		return "+%d MW" % roundi(def.power_output_mw)
	var draw: float = PowerRules.switch_mw(state, def)
	if draw <= 0.0:
		return ""
	var on: bool = PowerRules.is_switched_on(state, room, def)
	return "%s · %d MW" % [_tr(&"BASE_POWER_ON" if on else &"BASE_POWER_OFF"), roundi(draw)]


## The people assigned to [param room]: those inside it first (StaffRules.present), then the
## ones still walking there.
static func people(state: GameState, room: RoomState) -> Array[PersonState]:
	var out: Array[PersonState] = StaffRules.present(state, room)
	for person: PersonState in StaffRules.assigned(state, room):
		if not out.has(person):
			out.append(person)
	return out


## "STAFF 2/4 · 40 PTS/H" (the people at work there; the research points an hour
## only for a research building; in
## its place, why nothing moves there: "NO POWER", "STAFF RESTING"), or "" without slots.
static func staff(state: GameState, room: RoomState, def: RoomDef) -> String:
	if def.staff_slots <= 0:
		return ""
	var line: String = _tr(&"BASE_STAFF_LINE").format(
		{"n": StaffRules.working(state, room).size(), "of": def.staff_slots}
	)
	if def.research_discipline.is_empty():
		return line
	var stopped: String = LabPauseText.short(ResearchPause.reason(state, room)).to_upper()
	if stopped.is_empty():
		stopped = LabText.rate_short(ResearchSpeed.points_per_hour(state, room)).to_upper()
	return "%s · %s" % [line, stopped]


static func _tr(key: StringName) -> String:
	return TranslationServer.translate(key)
