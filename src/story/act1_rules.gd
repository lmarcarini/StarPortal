class_name Act1Rules
extends RefCounted
## The end of Act 1 (act1-locations.md section 1): the first contact with living people, which is
## the Kindred met at HEARTH or SHEAF (a Contact trip or a hail; they hold no other world). It
## sets the flag Act 2 builds on, once, and the Committee liaison then rings with the "Act 1
## complete" card (conv_act1_liaison, a phone contact of the Committee gated on the flag). Play
## continues; nothing else changes.
## Bible: docs/content/act1-locations.md section 1 (and section 5, HEARTH / SHEAF)

## The faction whose people live at HEARTH and SHEAF.
const KINDRED: StringName = &"faction_kindred"
## Flag (true) set once first contact is made. The hook for Act 2.
const COMPLETE_FLAG: StringName = &"act1_complete"
## The liaison's conversation.
const CONVERSATION: StringName = &"conv_act1_liaison"


## True once Act 1 has ended.
static func is_complete(state: GameState) -> bool:
	return state.flags.get(COMPLETE_FLAG, false) == true


## True when first contact has been made and Act 1 is not yet marked complete.
static func is_due(state: GameState) -> bool:
	return not is_complete(state) and state.factions.met.has(KINDRED)


## The daily check (called by FactionSystem.on_day): ends Act 1 on first contact. Returns true
## the day it does. The liaison's call is then picked by the usual contact round.
static func on_day(state: GameState) -> bool:
	if not is_due(state):
		return false
	state.flags[COMPLETE_FLAG] = true
	return true
