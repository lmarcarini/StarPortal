class_name ResearchSystem
extends SimSystem
## Advances each research building's project while the clock runs, the building is on and
## staff of its field are present, at the speed they give (ResearchSpeed); with no staff it
## makes no progress and keeps what it has. A finished project applies its effects, joins
## the done list, posts research_done(project id, room id) and notice_posted(&"research_done"),
## and the bench starts its next queued project. Every hour, projects that have become
## visible are revealed once each, posting research_revealed(project id).
## The permit desk's project goes on by the clock alone, day and night, whatever happens in the
## base.
## Bible: docs/content/research-and-progression.md sections 2-3

## Reason of the notice a finished project posts (the game never pauses for it).
const NOTICE_REASON: StringName = &"research_done"
## How often newly visible projects are looked for, in ticks (an in-game hour); a finished
## project looks at once.
const REVEAL_TICKS: int = 60


## Returns the system id, &"research".
func get_id() -> StringName:
	return &"research"


## Advances every bench; checks for new projects every REVEAL_TICKS.
func tick(state: GameState) -> void:
	if state.clock.tick % REVEAL_TICKS == 0:
		reveal_new(state)
	_advance_permit(state)
	if state.incursion.is_active() or state.research.benches.is_empty():
		return
	for room_id: StringName in state.research.benches:
		_advance(state, room_id)


## Once a day: benches waiting for money or requirements try their queues again, and
## a Drone researched before its manual existed gets it (DroneAdvice).
func on_day(state: GameState) -> void:
	for room_id: StringName in state.research.benches.keys():
		start_next(state, room_id)
	DroneAdvice.hand_manual(state)


## Records every newly visible project as revealed, posting research_revealed for each.
## Returns how many were revealed.
static func reveal_new(state: GameState) -> int:
	var found: Array[ResearchDef] = ResearchRules.newly_visible(state)
	for def: ResearchDef in found:
		state.research.revealed.append(def.id)
		state.events.post(&"research_revealed", [def.id])
	return found.size()


## Starts [param room_id]'s first queued project when nothing runs there and it can start
## now, posting research_queue_started for the Log.
static func start_next(state: GameState, room_id: StringName) -> bool:
	var bench: ResearchBench = state.research.bench_of(room_id)
	if bench == null or bench.is_running() or bench.queue.is_empty():
		return false
	var next: StringName = bench.queue[0]
	if not ResearchRules.can_start(state, next, room_id).is_ok:
		return false
	StartResearchCommand.begin(state, next, room_id)
	state.events.post(&"research_queue_started", [next, room_id])
	return true


## Empties the queues of buildings that no longer stand (those projects stay paid for), so they
## can be queued elsewhere. Their active projects stay, stranded with their progress, until
## another building goes on with them.
static func drop_dead_queues(state: GameState) -> void:
	for room_id: StringName in state.research.benches:
		var queue: Array[StringName] = state.research.benches[room_id].queue
		if queue.is_empty() or ResearchRules.has_place(state, room_id):
			continue
		queue.clear()
		state.events.post(&"research_queue_changed", [room_id])


## Moves permits that an older save has on a building's bench or in its queue to the permit desk,
## with their progress.
static func move_permits(state: GameState) -> void:
	var research: ResearchState = state.research
	var moved: Array[StringName] = []
	for room_id: StringName in research.benches:
		var bench: ResearchBench = research.benches[room_id]
		if room_id == ResearchRules.PERMIT_DESK:
			continue
		if _is_permit(state, bench.active):
			moved.append(research.set_aside(room_id))
		for project_id: StringName in bench.queue.duplicate():
			if _is_permit(state, project_id):
				bench.queue.erase(project_id)
				moved.append(project_id)
	if moved.is_empty():
		return
	var desk: ResearchBench = research.ensure_bench(ResearchRules.PERMIT_DESK)
	desk.queue.append_array(moved)
	if desk.is_running():
		return
	desk.active = desk.queue.pop_front()
	desk.ticks_done = research.paid.get(desk.active, 0)
	research.paid.erase(desk.active)


## Applies [param def]'s effects to [param state], marks it done, clears [param room_id]'s
## bench and posts research_done and the notice.
static func finish(state: GameState, def: ResearchDef, room_id: StringName) -> void:
	StoryRules.apply_all(state, def.effects, def.id)
	if not state.research.is_done(def.id):
		state.research.done.append(def.id)
	var bench: ResearchBench = state.research.bench_of(room_id)
	if bench != null and bench.active == def.id:
		bench.active = &""
		bench.ticks_done = 0
	state.research.paid.erase(def.id)
	state.events.post(&"research_done", [def.id, room_id])
	state.events.post(&"notice_posted", [NOTICE_REASON])
	reveal_new(state)


static func _is_permit(state: GameState, project_id: StringName) -> bool:
	var def: ResearchDef = state.research_defs.get(project_id)
	return def != null and def.is_permit()


func _advance_permit(state: GameState) -> void:
	var desk: ResearchBench = state.research.bench_of(ResearchRules.PERMIT_DESK)
	if desk == null or not desk.is_running():
		return
	var def: ResearchDef = state.research_defs.get(desk.active)
	if def == null:
		return
	desk.ticks_done += 1
	if desk.ticks_done >= ResearchRules.total_ticks(def):
		finish(state, def, ResearchRules.PERMIT_DESK)
		start_next(state, ResearchRules.PERMIT_DESK)


func _advance(state: GameState, room_id: StringName) -> void:
	var bench: ResearchBench = state.research.benches[room_id]
	if not bench.is_running():
		return
	var room: RoomState = state.base.find_room(room_id)
	if room == null:
		return
	var def: ResearchDef = state.research_defs.get(bench.active)
	# A requirement that stops holding (an artefact handed over mid-study) pauses the project.
	if def == null or ResearchRules.first_failing(state, def) != null:
		return
	bench.ticks_done += ResearchSpeed.step(state, room)
	if bench.ticks_done >= ResearchRules.total_ticks(def):
		finish(state, def, room_id)
		start_next(state, room_id)
