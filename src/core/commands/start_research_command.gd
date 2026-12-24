class_name StartResearchCommand
extends Command
## The player starts a research project at a research building of its discipline (&"" picks
## the first idle one): pays its full cost, spends its pieces and specimens, and makes it that
## bench's active project (ResearchSystem advances it). A bench named here that runs another
## project sets it aside, first in its queue, paid for and with its progress. A project paid for
## before (set aside, queued, or stranded by a demolished building) goes on from where it
## stopped, at no cost. Posts budget_changed and research_started(project id, room id).
## Bible: docs/content/research-and-progression.md section 3

## The command's stable type id.
const TYPE: StringName = &"start_research"

## The project to start.
var project_id: StringName = &""
## The research building (its running project is set aside), or &"" for the first idle one of
## the project's discipline.
var room_id: StringName = &""


## Returns a command that starts [param id] at [param room] (&"" picks one).
static func create(id: StringName, room: StringName = &"") -> StartResearchCommand:
	var command := StartResearchCommand.new()
	command.project_id = id
	command.room_id = room
	return command


## Rebuilds a command from its to_dict() data. Fails with &"malformed_command" when
## "project_id" is not a non-empty string or "room_id" is not a string.
static func from_dict(data: Dictionary) -> Result:
	var id: Variant = data.get("project_id")
	var room: Variant = data.get("room_id", "")
	if not SaveFields.is_id(id) or not room is String:
		return Result.fail(&"malformed_command", "start_research needs a project_id")
	return Result.ok(create(StringName(str(id)), StringName(str(room))))


## Returns &"start_research".
func get_type() -> StringName:
	return TYPE


## ResearchRules.can_start().
func validate(state: GameState) -> CommandResult:
	return ResearchRules.can_start(state, project_id, room_id)


## Pays and starts the project at its bench.
func apply(state: GameState) -> void:
	var def: ResearchDef = state.research_defs[project_id]
	var room: StringName = (
		room_id if not room_id.is_empty() else ResearchRules.pick_room(state, def)
	)
	begin(state, project_id, room)


## Makes [param project] the active project of [param room], paying for it in full unless it is
## paid for already (ResearchSpend.pay()), with the progress it had, and drops it from any queue
## (also used by the queue). The project it takes the bench from is set aside: it stays paid for,
## keeps its progress and goes first in this bench's queue, when that has room. Posts
## budget_changed (when it paid), research_queue_changed (when one was set aside) and
## research_started.
static func begin(state: GameState, project: StringName, room: StringName) -> void:
	var research: ResearchState = state.research
	for bench: ResearchBench in research.benches.values():
		bench.queue.erase(project)
	ResearchSpend.pay(state, state.research_defs[project])
	research.set_aside(ResearchRules.stranded_at(state, project))
	var bench: ResearchBench = research.ensure_bench(room)
	var set_aside: StringName = research.set_aside(room)
	if not set_aside.is_empty():
		if bench.queue.size() < ResearchRules.queue_max(state):
			bench.queue.push_front(set_aside)
		state.events.post(&"research_queue_changed", [room])
	bench.active = project
	bench.ticks_done = research.paid[project]
	research.paid.erase(project)
	state.events.post(&"research_started", [project, room])


## Returns JSON-safe data: the type, "project_id" and "room_id".
func to_dict() -> Dictionary:
	return {"type": String(TYPE), "project_id": String(project_id), "room_id": String(room_id)}
