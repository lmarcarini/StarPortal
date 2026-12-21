class_name ScriptedTrip
extends RefCounted
## The scripted first trip (docs/content/location-record.md section 1): the first team sent to
## SILL after the liaison's excavation call cannot fail. Every field check succeeds
## (FieldCheck.for_trip), whatever the purpose its far log is copied, and on its return the
## liaison calls a third time at once (conv_committee_reports, FactionSystem) to congratulate
## the player, point out the REPORT key and hand out the field training (FieldTraining).
## Saved as ExpeditionState.scripted and the [constant DONE_FLAG] flag.
## Bible: docs/content/location-record.md section 1

## The world of the first trip.
const WORLD_ID: StringName = &"world_sill"
## Flag set when the scripted trip is home; the third call waits for it.
const DONE_FLAG: StringName = &"first_trip_done"
## The flag the second call (the excavation photo) sets.
const CALLED_FLAG: StringName = &"excavation_call_made"
## The third call and the flag it sets.
const REPORTS: StringName = &"conv_committee_reports"
const REPORTS_FLAG: StringName = &"reports_call_made"
## Steps of the second call's request (request_first_trip), in order: dial the first world,
## send a team there, send a report on it (owner playtest 2026-12-10).
const DIAL: StringName = &"dial"
const TEAM: StringName = &"team"
const REPORT: StringName = &"report"
const STEPS: Array[StringName] = [DIAL, TEAM, REPORT]


## True when step [param line] of the first trip's request holds in [param state]: the first
## world Locked at least once, a team out there or home from it, a report on it paid.
static func is_step_done(state: GameState, line: StringName) -> bool:
	match line:
		DIAL:
			return state.worlds.has_reached(WORLD_ID, WorldsState.WorldStatus.LOCKED)
		TEAM:
			if state.flags.get(DONE_FLAG, false) == true:
				return true
			return state.expeditions.at_world(WORLD_ID) != null
		REPORT:
			var paid: Dictionary = state.worlds.reported.by_world.get(WORLD_ID, {})
			return not paid.is_empty()
	return false


## True when a team sent to [param world_id] now is the scripted first trip: SILL, after the
## second call, before the first trip came home.
static func applies(state: GameState, world_id: StringName) -> bool:
	if world_id != WORLD_ID or state.flags.get(DONE_FLAG, false) == true:
		return false
	return state.flags.get(CALLED_FLAG, false) == true


## Finishes the scripted trip to [param world_id]: the far log is copied (once) and the third
## call is let through.
static func complete(state: GameState, world_id: StringName) -> void:
	PurposeReturns.copy_far_log(state, world_id)
	state.flags[DONE_FLAG] = true
