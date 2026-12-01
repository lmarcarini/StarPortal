class_name ExpeditionReturns
extends RefCounted
## What a team brings back on its return, by purpose (docs/content/m9-expeditions-first.md
## section 4; m3-beyond-the-ring.md section 4, What comes back), applied by ExpeditionSystem.
## A Scientific survey makes the world SURVEYED (Confidence +3 the first time, as "New world
## surveyed"), raises the threat to GOOD with its reasons and the Biohazard to GOOD and files a
## survey report. A Salvage with a target marks it RECOVERED and files the object (recovering
## STILLWATER's anchor sets [constant ANCHOR_FLAG]); with no target it searches. Military,
## Archaeological and Contact are PurposeReturns'. A wasted day fails a Salvage with a target
## (the target stays recoverable) and an Archaeological trip; the others keep what they found.
## Every trip first answers to a Territorial faction on the world (AlignmentRules.team_trip).
## Call only from SimSystem.tick().
## Bible: docs/content/m9-expeditions-first.md section 4

## Source id of every report fact a team raises.
const SOURCE: StringName = &"team"
## The anchor: STILLWATER's iron object (docs/content/m3-beyond-the-ring.md section 3).
const ANCHOR_WORLD_ID: StringName = &"world_stillwater"
const ANCHOR_TARGET_ID: StringName = &"iron_object"
## Flag set when a team recovers the anchor.
const ANCHOR_FLAG: StringName = &"anchor_recovered"


## Applies what the team of [param state]'s expedition brings back; true when the trip
## succeeded. [param rng] is the expedition's seeded generator; finding icon ids for the debrief
## are appended to [param found].
static func apply(
	state: GameState, rng: RandomNumberGenerator, found: Array[StringName] = []
) -> bool:
	var plan: ExpeditionState = state.expedition
	AlignmentRules.team_trip(state, plan.world_id, plan.purpose)
	if plan.day_results.has(ExpeditionState.DAY_WASTED) and fails_on_waste(plan):
		return false
	var world: StringName = plan.world_id
	match plan.purpose:
		ExpeditionState.Purpose.MILITARY:
			PurposeReturns.military(state, world, found)
		ExpeditionState.Purpose.SCIENTIFIC:
			_survey(state, world)
		ExpeditionState.Purpose.SALVAGE:
			if plan.target_id.is_empty():
				PurposeReturns.mark_targets(state, world, found)
			else:
				_recover(state, world, plan.target_id)
		ExpeditionState.Purpose.ARCHAEOLOGICAL:
			PurposeReturns.archaeological(state, world, rng, found)
		ExpeditionState.Purpose.CONTACT:
			PurposeReturns.contact(state, world, found)
	return true


## True when a wasted day fails [param plan]: a Salvage with a target, or an Archaeological trip.
static func fails_on_waste(plan: ExpeditionState) -> bool:
	match plan.purpose:
		ExpeditionState.Purpose.SALVAGE:
			return not plan.target_id.is_empty()
		ExpeditionState.Purpose.ARCHAEOLOGICAL:
			return true
	return false


## True when [param target_id] on [param world_id] is the anchor.
static func is_anchor(world_id: StringName, target_id: StringName) -> bool:
	return world_id == ANCHOR_WORLD_ID and target_id == ANCHOR_TARGET_ID


static func _survey(state: GameState, world_id: StringName) -> void:
	if WorldProgress.raise_status(state, world_id, WorldsState.WorldStatus.SURVEYED):
		ConfidenceEvents.raise(
			state, ConfidenceRules.SURVEYED, world_id, Vector2i(1, ConfidenceRules.SURVEY_CHANGE)
		)
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts != null:
		WorldProgress.raise_threat_good(state, world_id, SOURCE, facts)
	WorldProgress.raise_fact(
		state,
		WorldProgress.FactChange.create(
			world_id, WorldReport.Fact.BIOHAZARD, WorldReport.Confidence.GOOD, SOURCE
		)
	)
	state.expeditions.add_document("survey_report", world_id, &"", state.clock.tick)


static func _recover(state: GameState, world_id: StringName, target_id: StringName) -> void:
	if not WorldProgress.raise_target(state, world_id, target_id, TargetStates.State.RECOVERED):
		return
	state.expeditions.add_document("object", world_id, target_id, state.clock.tick)
	if is_anchor(world_id, target_id):
		state.flags[ANCHOR_FLAG] = true
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	var target: WorldTarget = null if facts == null else facts.find_target(target_id)
	if target != null and not target.artefact_id.is_empty():
		StoryRulesItems.give_artefact(state, target.artefact_id)
