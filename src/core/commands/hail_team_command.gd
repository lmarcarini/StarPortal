class_name HailTeamCommand
extends Command
## HAIL TEAM (M9-06): the base hails its team through the wormhole it holds open to the team's
## world: the base hears where the team is and how it is (team_hailed) and a conversation opens
## whose answers are the orders (TeamOrderEffect): the hail conversation for a team AWAY (carry
## on, come home, stay longer), the distress conversation for a team MISSING (come through,
## which replaces the old Signal, or hold on). Costs nothing beyond holding the wormhole open.
## Bible: docs/content/m9-expeditions-first.md section 7; interface-rethink.md section 4

## The command's stable type id.
const TYPE: StringName = &"hail_team"

## Rebuilds the command; it has no fields.
@warning_ignore("unused_parameter")
static func from_dict(data: Dictionary) -> Result:  # gdlint: ignore=unused-argument
	return Result.ok(HailTeamCommand.new())


## Returns &"hail_team".
func get_type() -> StringName:
	return TYPE


## Rejects with &"no_radio" before the Ring radio (S18), &"no_team_there" unless a wormhole of the
## base is open to the team's world, &"team_coming" while a missing team is already coming through,
## and &"conversation_running" while a conversation runs.
func validate(state: GameState) -> CommandResult:
	if not ResearchPerks.has(state, ResearchPerks.RING_RADIO):
		return CommandResult.fail(&"no_radio")
	if not TeamContactRules.can_hail_team(state):
		return CommandResult.fail(&"no_team_there")
	var plan: ExpeditionState = TeamContactRules.talk_target(state)
	if plan.mode == ExpeditionState.Mode.MISSING and plan.signal_tick >= 0:
		return CommandResult.fail(&"team_coming")
	if state.conversations.active != null:
		return CommandResult.fail(&"conversation_running")
	return CommandResult.ok()


## Hears the team (TeamContactRules.talk_target, the team on the Ring's world; M10-03): posts
## team_hailed(world, days done, days, light, serious).
func apply(state: GameState) -> void:
	TeamContactRules.hear(state)
	var plan: ExpeditionState = TeamContactRules.talk_target(state)
	var hurt: Vector2i = ExpeditionSystem.injuries(state)
	state.events.post(&"team_hailed", [plan.world_id, plan.heard_days, plan.days(), hurt.x, hurt.y])
	var missing: bool = plan.mode == ExpeditionState.Mode.MISSING
	var conversation: StringName = (
		TeamContactRules.CALL_CONVERSATION if missing else TeamContactRules.HAIL_CONVERSATION
	)
	if ConversationRules.start(state, conversation, &"wormhole", plan.world_id):
		state.conversations.active.voice = TeamVoice.of(state, plan)


## Returns JSON-safe data: just the type.
func to_dict() -> Dictionary:
	return {"type": String(TYPE)}
