class_name SendTeamCommand
extends Command
## Send team (M9, docs/content/m9-expeditions-first.md section 2): the picked team goes through
## the open outgoing wormhole at once, with no plan beforehand, so it is never cut off on the
## way. The leader's role sets the purpose (PurposeRules). Refused as ExpeditionRules.send_error()
## says (with ExpeditionRules.NOT_ENOUGH_TIME_TEXT as the detail of a short wormhole), and a long
## stay without Field camp. The team keeps its rooms but is out of them until the return
## (StaffRules.working()). The team takes a free slot of ExpeditionsState and the next team
## number (M10) and opens its page of the Expedition history (TripPages, M12-04). Posts
## team_sent(world id, purpose, team names). No trip is blind any more
## (M12-02): the team faces the world's real threats whatever the base knew.
## Bible: docs/content/m9-expeditions-first.md sections 2 and 3

## The command's stable type id.
const TYPE: StringName = &"send_team"

## The team to send.
var pick: TeamPick = TeamPick.new()


## A command sending [param team].
static func create(team: TeamPick) -> SendTeamCommand:
	var command: SendTeamCommand = SendTeamCommand.new()
	command.pick = team.duplicate()
	return command


## Rebuilds a command from its to_dict() data ({"type", "pick"}).
static func from_dict(data: Dictionary) -> Result:
	var read: Result = TeamPick.from_dict(data.get("pick"))
	if not read.is_ok:
		return read
	var team: TeamPick = read.value
	return Result.ok(create(team))


## Returns &"send_team".
func get_type() -> StringName:
	return TYPE


## Rejects what ExpeditionRules.send_error() gives, and a long stay without Field camp.
func validate(state: GameState) -> CommandResult:
	var error: StringName = ExpeditionRules.send_error(state, pick)
	if error == ExpeditionRules.NOT_ENOUGH_TIME:
		return CommandResult.fail(error, ExpeditionRules.NOT_ENOUGH_TIME_TEXT)
	if not error.is_empty():
		return CommandResult.fail(error)
	if pick.long_stay and not ResearchPerks.has(state, ResearchPerks.FIELD_CAMP):
		return CommandResult.fail(&"needs_research", "field_camp")
	return CommandResult.ok()


## Sends the team through.
func apply(state: GameState) -> void:
	var plan: ExpeditionState = state.expeditions.free_slot()
	var purpose: ExpeditionState.Purpose = PurposeRules.of_pick(state, pick)
	plan.depart(pick, state.gate.connected_world_id, purpose, state.clock.tick)
	plan.number = state.expeditions.take_number()
	plan.scripted = ScriptedTrip.applies(state, plan.world_id)
	TeamContactRules.hear(state)
	TripPages.open(state, plan)
	state.events.post(
		&"team_sent", [plan.world_id, plan.purpose, ExpeditionSystem.team_names(state)]
	)


## Returns JSON-safe data: the type and the pick.
func to_dict() -> Dictionary:
	return {"type": String(TYPE), "pick": pick.to_dict()}
