class_name ExpeditionUnlock
extends RefCounted
## The Expeditions unlock (docs/content/m3-beyond-the-ring.md section 4). When the first world is
## Locked (M4c-22; it was Probed before) (or an expedition card calls [method unlock]), the game
## sets the [constant FLAG] flag and the Infirmary joins the Base build palette (not research).
## Nobody joins the base with it: every soldier is hired (owner decision 2026-12-21). Changes only
## the GameState it is given: call it from Command.apply() or SimSystem.tick() (StaffCareSystem),
## or from a test.
## Bible: docs/content/m3-beyond-the-ring.md sections 4 and 9

## Flag set (true) once Expeditions are unlocked; expedition cards read it through
## [method is_unlocked].
const FLAG: StringName = &"expeditions_unlocked"
## The room def the unlock adds to the Base palette.
const INFIRMARY_DEF: StringName = &"room_infirmary"


## True once Expeditions are unlocked in [param state].
static func is_unlocked(state: GameState) -> bool:
	return state.flags.get(FLAG, false) == true


## True when [param state] should unlock now: not yet unlocked and some world Locked.
static func is_due(state: GameState) -> bool:
	if is_unlocked(state):
		return false
	for world_id: StringName in state.worlds.statuses:
		if state.worlds.has_reached(world_id, WorldsState.WorldStatus.LOCKED):
			return true
	return false


## Unlocks Expeditions in [param state]: sets the flag and lets the Infirmary be
## built. Returns false, changing nothing, when already unlocked.
static func unlock(state: GameState) -> bool:
	if is_unlocked(state):
		return false
	state.flags[FLAG] = true
	UnlockRules.apply_to_game(state, UnlockRules.EFFECT_UNLOCK_ROOM, INFIRMARY_DEF)
	return true
