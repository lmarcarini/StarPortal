class_name FieldTraining
extends RefCounted
## The field training (docs/content/location-record.md section 1): four optional requests the
## liaison's third call pins to the request board, one per expedition purpose except Contact, so
## the player learns what each leader's trip does (owner, 2026-12-21). They have no deadline and
## no order, and any location counts. Pure, read only: a line is read from the trip pages and the
## targets' states, so nothing new is saved but the stamp of the call.
## Bible: docs/content/location-record.md section 1

## Flag stamped with the tick of the third call: only trips home after it count, so the scripted
## first trip does not.
const SINCE_FLAG: StringName = &"field_training_since"
## An object found that a team can bring home, and one brought home.
const FIND: StringName = &"find"
const RECOVER: StringName = &"recover"
## The lines that are a trip of one purpose, home with its work done.
const TRIPS: Dictionary[StringName, ExpeditionState.Purpose] = {
	&"survey": ExpeditionState.Purpose.SURVEY,
	&"scientific": ExpeditionState.Purpose.SCIENTIFIC,
	&"archaeological": ExpeditionState.Purpose.ARCHAEOLOGICAL,
}
## Every line a FieldTrainingCondition may name.
const LINES: Array[StringName] = [&"survey", &"scientific", &"archaeological", FIND, RECOVER]


## True when [param line] holds in [param state].
static func is_done(state: GameState, line: StringName) -> bool:
	match line:
		FIND:
			return _any_target(state, TargetStates.State.RECOVERABLE)
		RECOVER:
			return _any_target(state, TargetStates.State.RECOVERED)
	return TRIPS.has(line) and _trip_made(state, TRIPS[line])


static func _trip_made(state: GameState, purpose: ExpeditionState.Purpose) -> bool:
	if not state.flags.has(SINCE_FLAG):
		return false
	var since: int = type_convert(state.flags[SINCE_FLAG], TYPE_INT)
	return state.expeditions.trips.any(
		func(page: TripPage) -> bool:
			return page.purpose == purpose and page.outcome == "success" and page.ended_tick > since
	)


static func _any_target(state: GameState, least: TargetStates.State) -> bool:
	for targets: Dictionary in state.worlds.targets.by_world.values():
		for reached: TargetStates.State in targets.values():
			if reached >= least:
				return true
	return false
