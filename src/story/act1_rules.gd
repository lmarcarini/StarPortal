class_name Act1Rules
extends RefCounted
## The end of Act 1 (act1-locations.md section 1): the first contact with living people, which is
## the Ushen met face to face at HEARTH or SHEAF by a Contact trip (FirstMeeting; a hail only
## gets their knocking, and they hold no other world). It
## sets the flag Act 2 builds on, once, and posts act_completed, which shows the "Act 1
## complete" card (ActCard). Earth does not know yet: the Committee liaison rings
## (conv_act1_liaison) balance.people_call_minutes after the player first reports a world with
## living people (ReportRules.INHABITANTS), and never if they report none (owner, 2026-12-21).
## Call the changing functions only from Command.apply() or SimSystem.tick().
## Bible: docs/content/act1-locations.md section 1 (and section 5, HEARTH / SHEAF)

## The faction whose people live at HEARTH and SHEAF.
const FIRST_PEOPLE: StringName = &"faction_ushen"
## Flag (true) set once first contact is made. The hook for Act 2.
const COMPLETE_FLAG: StringName = &"act1_complete"
## Flag stamped with the tick living people were first reported. The hook for hiding them.
const REPORTED_FLAG: StringName = &"people_reported_tick"
## Flag (true) set when the Committee has read that report: the liaison's call waits for it.
const CALL_FLAG: StringName = &"people_call_due"
## The liaison's conversation.
const CONVERSATION: StringName = &"conv_act1_liaison"


## True once Act 1 has ended.
static func is_complete(state: GameState) -> bool:
	return state.flags.get(COMPLETE_FLAG, false) == true


## True when first contact has been made and Act 1 is not yet marked complete.
static func is_due(state: GameState) -> bool:
	return not is_complete(state) and state.factions.met.has(FIRST_PEOPLE)


## Every tick (FactionSystem): ends Act 1 on first contact, once the conversation that made it
## is over. Returns true the tick it does.
static func end_act(state: GameState) -> bool:
	if not is_due(state) or state.conversations.active != null:
		return false
	state.flags[COMPLETE_FLAG] = true
	state.events.post(&"act_completed", [1])
	return true


## Notes that a report just sent (its [param lines]) told the Committee of living people; only
## the first such report counts.
static func on_report(state: GameState, lines: Array[ReportRules.Line]) -> void:
	if state.flags.has(REPORTED_FLAG):
		return
	for line: ReportRules.Line in lines:
		if line.finding.kind == ReportRules.INHABITANTS:
			state.flags[REPORTED_FLAG] = state.clock.tick
			return


## True while the liaison's call about living people should ring: reported long enough ago and
## not heard yet. Sets [constant CALL_FLAG], which the conversation asks for.
static func call_due(state: GameState) -> bool:
	if not state.flags.has(REPORTED_FLAG) or state.conversations.count.get(CONVERSATION, 0) > 0:
		return false
	if state.flags.get(CALL_FLAG, false) != true:
		var since: int = type_convert(state.flags[REPORTED_FLAG], TYPE_INT)
		if state.clock.tick - since < state.balance.people_call_minutes:
			return false
		state.flags[CALL_FLAG] = true
	return true
