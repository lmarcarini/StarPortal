class_name ExpeditionReturns
extends RefCounted
## What a team brings back on its return (docs/content/location-record.md section 4, Step 4;
## m9-expeditions-first.md section 4), applied by ExpeditionSystem. Every trip first answers to
## a Territorial faction on the world (AlignmentRules.team_trip) and makes the world VISITED;
## every member fills their field (ProfessionReturns). Then the purpose: its leader's field and its
## own facts go to Confirmed (PurposeReturns.confirm) and it does its special action. Survey:
## the world Surveyed. Scientific: samples, one specimen more than any trip brings, and a
## survey report. Salvage with a target marks it RECOVERED and files the object (recovering
## STILLWATER's anchor sets [constant ANCHOR_FLAG]); with no target it searches. Archaeological
## and Contact are PurposeReturns'. A wasted day fails a Salvage with a target (the target stays
## recoverable) and an Archaeological trip: the members still fill their fields, but the purpose
## adds nothing. No trip is blind (M12-02). Call only from SimSystem.tick().
## Bible: docs/content/location-record.md section 4; m9-expeditions-first.md section 4

## Source id of every report fact a team raises.
const SOURCE: StringName = &"team"
## The anchor: STILLWATER's iron object (docs/content/m3-beyond-the-ring.md section 3).
const ANCHOR_WORLD_ID: StringName = &"world_stillwater"
const ANCHOR_TARGET_ID: StringName = &"iron_object"
## Flag set when a team recovers the anchor.
const ANCHOR_FLAG: StringName = &"anchor_recovered"


## Applies what the team of [param state]'s expedition brings back; true when the trip
## succeeded. [param rng] is the expedition's seeded generator; finding icon ids for the debrief
## are appended to [param found], and the saved names of the facts each member raised to
## [param added] (by person id; what the purpose confirmed is the leader's).
static func apply(
	state: GameState,
	rng: RandomNumberGenerator,
	found: Array[StringName] = [],
	added: Dictionary = {}
) -> bool:
	var plan: ExpeditionState = state.expedition
	var world: StringName = plan.world_id
	AlignmentRules.team_trip(state, world, plan.purpose)
	WorldProgress.raise_status(state, world, WorldsState.WorldStatus.VISITED)
	var people: Array[PersonState] = ProfessionReturns.team(state)
	_merge(added, ProfessionReturns.fill(state, world, people, found))
	if plan.scripted:
		ScriptedTrip.complete(state, world)
	elif plan.day_results.has(ExpeditionState.DAY_WASTED) and fails_on_waste(plan):
		return false
	var confirmed: Array[String] = PurposeReturns.confirm(state, world, plan.purpose, found)
	if not people.is_empty():
		_merge(added, {people[0].id: confirmed})
	match plan.purpose:
		ExpeditionState.Purpose.SURVEY:
			PurposeReturns.survey(state, world)
		ExpeditionState.Purpose.SCIENTIFIC:
			_scientific(state, world)
		ExpeditionState.Purpose.SALVAGE:
			if plan.target_id.is_empty():
				PurposeReturns.mark_targets(state, world, found)
			else:
				_recover(state, world, plan.target_id)
		ExpeditionState.Purpose.ARCHAEOLOGICAL:
			PurposeReturns.mark_targets(state, world, found)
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


## The Scientific trip's special action: samples (one specimen, on top of the one any trip
## brings home) and the survey report.
static func _scientific(state: GameState, world_id: StringName) -> void:
	SpecimenRules.add(state, world_id)
	state.expeditions.add_document("survey_report", world_id, &"", state.clock.tick)


## Adds the fact names of [param more] to [param added], by person id, without repeats.
static func _merge(added: Dictionary, more: Dictionary) -> void:
	for person_id: Variant in more:
		var list: Array = added.get(person_id, [])
		for name: Variant in more[person_id]:
			if not name in list:
				list.append(name)
		if not list.is_empty():
			added[person_id] = list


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
