class_name ResearchRules
extends RefCounted
## Pure rules of research (docs/content/research-and-progression.md sections 2-3): which
## projects the player can see, which can start where, and the queues. Each research
## building (a room whose def names a discipline) runs one project with its own queue;
## progress comes from that building's own staff (ResearchSpeed). A project is visible only
## once revealed: done, running or queued, recorded as revealed, or its discipline is open
## (from the start, or by a building) and its needs and reveal conditions hold. Story
## projects never show until the story reveals them. Never touches a Node or an autoload,
## and never changes the state.
## Permits (ResearchDef.PERMITS) wait at the permit desk, a bench without a building, one at a
## time beside everything the buildings research.
## Bible: docs/content/research-and-progression.md sections 2-3

## The Research Lab's def id.
const LAB_DEF: StringName = &"room_research_lab"
## Disciplines open from the start (section 3): their projects show before their building
## stands (they cannot start until it does).
const START_DISCIPLINES: Array[StringName] = [&"engineering", &"science", ResearchDef.PERMITS]
## The id of the permit desk's bench in ResearchState.benches; no room has it.
const PERMIT_DESK: StringName = &"permits"
## Ticks in an hour.
const TICKS_PER_HOUR: int = TimeMath.TICKS_PER_DAY / 24

static var _cached_defs_id: int = 0
static var _cached_size: int = -1
static var _cached_list: Array[ResearchDef] = []


## Every ResearchDef of [param state], in list order (discipline order, then order, then id).
## Cached per set of def objects (the list is read only).
static func projects(state: GameState) -> Array[ResearchDef]:
	var defs_id: int = hash(state.research_defs.values())
	if defs_id == _cached_defs_id and state.research_defs.size() == _cached_size:
		return _cached_list
	var list: Array[ResearchDef] = []
	list.assign(state.research_defs.values())
	list.sort_custom(_before)
	_cached_defs_id = defs_id
	_cached_size = list.size()
	_cached_list = list
	return list


## The research buildings of [param discipline] in [param state] that stand (built, not
## coming down), in base order.
static func buildings(state: GameState, discipline: StringName) -> Array[RoomState]:
	var found: Array[RoomState] = []
	for room: RoomState in state.base.rooms:
		var def: RoomDef = state.room_defs.get(room.def_id)
		if def != null and def.research_discipline == discipline and PowerRules.is_standing(room):
			found.append(room)
	return found


## The open disciplines: those of the start and those with a standing building, in
## ResearchDef.DISCIPLINES order.
static func open_disciplines(state: GameState) -> Array[StringName]:
	var found: Array[StringName] = []
	for discipline: StringName in ResearchDef.DISCIPLINES:
		if discipline in START_DISCIPLINES or not buildings(state, discipline).is_empty():
			found.append(discipline)
	return found


## True when [param def] may be shown: done, running, queued or revealed; or (not a story
## project) its discipline is open, its needs are done and its reveal conditions hold.
static func visible(state: GameState, def: ResearchDef) -> bool:
	return _is_known(state, def) or reveals_now(state, def)


## True when [param def] is done, revealed, running or queued.
static func _is_known(state: GameState, def: ResearchDef) -> bool:
	var research: ResearchState = state.research
	if research.is_done(def.id) or research.revealed.has(def.id) or research.is_paid(def.id):
		return true
	return (
		not research.room_running(def.id).is_empty() or not research.room_queuing(def.id).is_empty()
	)


## True when [param def] (not yet revealed) qualifies to be revealed in [param state].
static func reveals_now(state: GameState, def: ResearchDef) -> bool:
	if not def.discipline in START_DISCIPLINES and buildings(state, def.discipline).is_empty():
		return false
	return _qualifies(state, def)


## True when [param def], whose discipline is open, may be revealed: not a story project, its
## needs are done and its reveal conditions hold.
static func _qualifies(state: GameState, def: ResearchDef) -> bool:
	if def.story:
		return false
	for need: StringName in def.needs:
		if not state.research.is_done(need):
			return false
	return StoryRules.failing(state, def.reveal_when).is_empty()


## True when [param def] is visible, not done, not running or queued, and its start
## requirements hold (it may still wait for money, materials or an idle bench).
static func available(state: GameState, def: ResearchDef) -> bool:
	var research: ResearchState = state.research
	if not visible(state, def) or research.is_done(def.id):
		return false
	if not running_at(state, def.id).is_empty():
		return false
	return first_failing(state, def) == null


## The standing building that runs [param project_id], or &"".
static func running_at(state: GameState, project_id: StringName) -> StringName:
	if not stranded_at(state, project_id).is_empty():
		return &""
	return state.research.room_running(project_id)


## The demolished (or coming down) building whose bench still holds [param project_id] and its
## progress, or &"". Another building of its discipline can go on with it, already paid for.
static func stranded_at(state: GameState, project_id: StringName) -> StringName:
	var room_id: StringName = state.research.room_running(project_id)
	if room_id.is_empty() or has_place(state, room_id):
		return &""
	return room_id


## True when [param project_id] needs no more money or materials: it runs, waits paid for, or is
## stranded.
static func is_paid_for(state: GameState, project_id: StringName) -> bool:
	var research: ResearchState = state.research
	return research.is_paid(project_id) or not research.room_running(project_id).is_empty()


## Most projects a bench's queue takes.
static func queue_max(state: GameState) -> int:
	return 5 if state.balance == null else state.balance.research_queue_max


## True when [param room_id] is a room that stands (built, not coming down).
static func has_standing_room(state: GameState, room_id: StringName) -> bool:
	var room: RoomState = state.base.find_room(room_id)
	return room != null and PowerRules.is_standing(room)


## True when the bench of [param room_id] can work: its room stands, or it is the permit desk.
static func has_place(state: GameState, room_id: StringName) -> bool:
	return room_id == PERMIT_DESK or has_standing_room(state, room_id)


## The visible projects of [param state], in list order; with [param discipline], of that
## discipline only. Nothing invisible is ever returned.
static func visible_projects(state: GameState, discipline: StringName = &"") -> Array[ResearchDef]:
	var found: Array[ResearchDef] = []
	for def: ResearchDef in projects(state):
		if (discipline.is_empty() or def.discipline == discipline) and visible(state, def):
			found.append(def)
	return found


## The visible projects not yet recorded as revealed (to reveal, with an event, once).
static func newly_visible(state: GameState) -> Array[ResearchDef]:
	var found: Array[ResearchDef] = []
	if state.research.revealed.size() >= state.research_defs.size():
		return found
	var open: Array[StringName] = open_disciplines(state)
	for def: ResearchDef in projects(state):
		if state.research.revealed.has(def.id) or not def.discipline in open:
			continue
		if _is_known(state, def) or _qualifies(state, def):
			found.append(def)
	return found


## Whether [param project_id] may start now in [param room_id] (&"" picks the first idle
## building of its discipline): ok, or failed with &"unknown_project" (also when not
## visible), &"project_done", &"project_running", &"needs_building" or &"wrong_building" (detail:
## the project's discipline), &"bench_busy", &"needs_project" (detail: the first unmet need),
## &"requirement_unmet", &"needs_pieces", &"needs_specimens" or &"insufficient_funds" (detail:
## the cost in $k). A project paid for already needs no materials or money. Only a bench named by
## [param room_id] sets its running project aside; with none named, no idle bench is
## &"bench_busy".
static func can_start(
	state: GameState, project_id: StringName, room_id: StringName = &""
) -> CommandResult:
	var def: ResearchDef = state.research_defs.get(project_id)
	if def == null or not visible(state, def):
		return CommandResult.fail(&"unknown_project", String(project_id))
	if state.research.is_done(project_id):
		return CommandResult.fail(&"project_done", String(project_id))
	if not running_at(state, project_id).is_empty():
		return CommandResult.fail(&"project_running", String(project_id))
	var where: CommandResult = _bench_check(state, def, room_id)
	if not where.is_ok:
		return where
	for need: StringName in def.needs:
		if not state.research.is_done(need):
			return CommandResult.fail(&"needs_project", String(need))
	if first_failing(state, def) != null:
		return CommandResult.fail(&"requirement_unmet", String(project_id))
	return _price_check(state, def)


## Whether [param def] can be paid for now, all at once; ok when it is already.
static func _price_check(state: GameState, def: ResearchDef) -> CommandResult:
	if is_paid_for(state, def.id):
		return CommandResult.ok()
	var material: StringName = ResearchMaterials.missing(state, def)
	if not material.is_empty():
		return CommandResult.fail(material, String(def.id))
	var funds_error: StringName = state.budget.spend_error(def.cost_k)
	if not funds_error.is_empty():
		return CommandResult.fail(funds_error, "%d" % def.cost_k)
	return CommandResult.ok()


## The room [param def] would start in when the player names none: the first idle building
## of its discipline, else the first; &"" when there is none.
static func pick_room(state: GameState, def: ResearchDef) -> StringName:
	if def.is_permit():
		return PERMIT_DESK
	var rooms: Array[RoomState] = buildings(state, def.discipline)
	for room: RoomState in rooms:
		var bench: ResearchBench = state.research.bench_of(room.id)
		if bench == null or not bench.is_running():
			return room.id
	return &"" if rooms.is_empty() else rooms[0].id


## The first of [param def]'s requires that does not hold in [param state], or null. A task to do
## first (FieldTaskCondition) is asked only before the project is paid for, so a project a save
## already had running goes on.
static func first_failing(state: GameState, def: ResearchDef) -> ConditionDef:
	for failing: ConditionDef in StoryRules.failing(state, def.requires):
		if not (failing is FieldTaskCondition and is_paid_for(state, def.id)):
			return failing
	return null


## Ticks of work [param def] needs: its hours in ticks, the time for a standard crew.
## The same number is its cost in research points (ResearchSpeed).
static func total_ticks(def: ResearchDef) -> int:
	return def.hours * TICKS_PER_HOUR


## Why the first queued project of [param room_id] has not started: &"" when nothing waits
## or it runs; &"waiting_for_funds", &"requirements_not_met" or the can_start() code.
static func queue_wait(state: GameState, room_id: StringName) -> StringName:
	var bench: ResearchBench = state.research.bench_of(room_id)
	if bench == null or bench.is_running() or bench.queue.is_empty():
		return &""
	var result: CommandResult = can_start(state, bench.queue[0], room_id)
	if result.is_ok:
		return &""
	match result.error_code:
		&"insufficient_funds":
			return &"waiting_for_funds"
		&"requirement_unmet", &"needs_project", &"needs_pieces", &"needs_specimens":
			return &"requirements_not_met"
	return result.error_code


## Why [param project_id] cannot be queued at [param room_id]: &"" when it can;
## &"unknown_project" (also not visible), &"project_done", &"already_queued",
## &"project_running", &"wrong_building", &"queue_full", or why it cannot be paid for now
## (&"requirement_unmet", &"needs_pieces", &"needs_specimens", &"insufficient_funds"): a project
## is paid for in full when it joins a queue.
static func queue_error(
	state: GameState, project_id: StringName, room_id: StringName
) -> StringName:
	return queue_check(state, project_id, room_id).error_code


## As [method queue_error], with the detail can_start() gives (&"wrong_building" also when no
## building of the discipline stands).
static func queue_check(
	state: GameState, project_id: StringName, room_id: StringName
) -> CommandResult:
	var place: StringName = _queue_place_error(state, project_id, room_id)
	var def: ResearchDef = state.research_defs.get(project_id)
	if place == &"wrong_building":
		return CommandResult.fail(place, String(def.discipline))
	if not place.is_empty():
		return CommandResult.fail(place)
	if first_failing(state, def) != null:
		return CommandResult.fail(&"requirement_unmet", String(project_id))
	return _price_check(state, def)


static func _queue_place_error(
	state: GameState, project_id: StringName, room_id: StringName
) -> StringName:
	var def: ResearchDef = state.research_defs.get(project_id)
	if def == null or not visible(state, def):
		return &"unknown_project"
	if state.research.is_done(project_id):
		return &"project_done"
	if not state.research.room_queuing(project_id).is_empty():
		return &"already_queued"
	if not running_at(state, project_id).is_empty():
		return &"project_running"
	if not _is_building_of(state, room_id, def.discipline):
		return &"wrong_building"
	var bench: ResearchBench = state.research.bench_of(room_id)
	if bench != null and bench.queue.size() >= queue_max(state):
		return &"queue_full"
	return &""


static func _bench_check(state: GameState, def: ResearchDef, room_id: StringName) -> CommandResult:
	if not def.is_permit() and buildings(state, def.discipline).is_empty():
		return CommandResult.fail(&"needs_building", String(def.discipline))
	var room: StringName = room_id if not room_id.is_empty() else pick_room(state, def)
	if not _is_building_of(state, room, def.discipline):
		return CommandResult.fail(&"wrong_building", String(def.discipline))
	var bench: ResearchBench = state.research.bench_of(room)
	if room_id.is_empty() and bench != null and bench.is_running():
		return CommandResult.fail(&"bench_busy", String(bench.active))
	return CommandResult.ok()


static func _is_building_of(state: GameState, room_id: StringName, discipline: StringName) -> bool:
	if discipline == ResearchDef.PERMITS:
		return room_id == PERMIT_DESK
	for room: RoomState in buildings(state, discipline):
		if room.id == room_id:
			return true
	return false


static func _before(a: ResearchDef, b: ResearchDef) -> bool:
	var da: int = ResearchDef.DISCIPLINES.find(a.discipline)
	var db: int = ResearchDef.DISCIPLINES.find(b.discipline)
	if da != db:
		return da < db
	if a.order != b.order:
		return a.order < b.order
	return String(a.id) < String(b.id)
