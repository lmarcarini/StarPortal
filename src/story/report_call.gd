class_name ReportCall
extends RefCounted
## A liaison's call that follows a report by balance.people_call_minutes: the Committee needs the
## time to read it. The report stamps one flag with its tick; once the wait is over this sets a
## second flag, which the conversation asks for (Act1Rules, KindredTrail).
## Call only from SimSystem.tick().
## Bible: docs/content/act1-locations.md section 1, docs/content/first-contact.md section 3


## True while [param conversation] should ring: [param reported_flag] was stamped long enough ago
## and the call was not heard yet. Sets [param call_flag].
static func is_due(
	state: GameState, reported_flag: StringName, call_flag: StringName, conversation: StringName
) -> bool:
	if not state.flags.has(reported_flag) or state.conversations.count.get(conversation, 0) > 0:
		return false
	if state.flags.get(call_flag, false) != true:
		var since: int = type_convert(state.flags[reported_flag], TYPE_INT)
		if state.clock.tick - since < state.balance.people_call_minutes:
			return false
		state.flags[call_flag] = true
	return true
