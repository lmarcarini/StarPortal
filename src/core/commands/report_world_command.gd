class_name ReportWorldCommand
extends Command
## The player sends a report on one world to the government (the record's REPORT key, M11-07):
## every finding new, or newly raised in state, since the last report is paid at once
## (ReportRules.due), and the world's reported record keeps what was paid, so the next report
## pays only the difference. The payment also counts in today's report income (M11-08).
## The first report on living people is noted for the liaison's call (Act1Rules.on_report).
## Posts world_reported(world id, amount $k, findings) for the Log line and the wire card, and
## budget_changed.
## Bible: docs/content/location-record.md section 6 (money: reports),
## technical-architecture.md#simulation-clock-and-commands

## The command's stable type id.
const TYPE: StringName = &"report_world"

## The world reported on; in the galaxy and known (status above UNKNOWN).
var world_id: StringName = &""


## Returns a command reporting on [param world].
static func create(world: StringName) -> ReportWorldCommand:
	var command := ReportWorldCommand.new()
	command.world_id = world
	return command


## Rebuilds a command from its to_dict() [param data]. Fails with &"malformed_command" when
## "world_id" is not a string.
static func from_dict(data: Dictionary) -> Result:
	var world: Variant = data.get("world_id")
	if not world is String:
		return Result.fail(&"malformed_command", "%s needs a string world_id" % TYPE)
	return Result.ok(create(StringName(str(world))))


## Returns &"report_world".
func get_type() -> StringName:
	return TYPE


## Rejects a world not in the galaxy or not yet known (&"unknown_world") and a report with
## nothing new to pay (&"nothing_to_report").
func validate(state: GameState) -> CommandResult:
	if state.galaxy == null or state.galaxy.get_world(world_id) == null:
		return CommandResult.fail(&"unknown_world", String(world_id))
	if state.worlds.status_of(world_id) == WorldsState.WorldStatus.UNKNOWN:
		return CommandResult.fail(&"unknown_world", String(world_id))
	if ReportRules.total_k(ReportRules.due(state, world_id)) <= 0:
		return CommandResult.fail(&"nothing_to_report", String(world_id))
	return CommandResult.ok()


## Pays every due line, records it as paid, and posts world_reported and budget_changed.
func apply(state: GameState) -> void:
	var lines: Array[ReportRules.Line] = ReportRules.due(state, world_id)
	for line: ReportRules.Line in lines:
		var paid := ReportedFindings.Paid.new()
		paid.kind = line.finding.kind
		paid.percent = line.finding.percent
		paid.rate = line.rate
		state.worlds.reported.record(world_id, line.finding.id, paid)
	Act1Rules.on_report(state, lines)
	KindredTrail.on_report(state, world_id, lines)
	var total: int = ReportRules.total_k(lines)
	state.budget.credit(total)
	state.committee.add_report_payment(total)
	state.events.post(&"world_reported", [world_id, total, lines.size()])
	state.events.post(&"budget_changed", [state.budget.funds_k])


## Returns JSON-safe data: type and world id.
func to_dict() -> Dictionary:
	return {"type": String(TYPE), "world_id": String(world_id)}
