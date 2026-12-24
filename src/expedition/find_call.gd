class_name FindCall
extends RefCounted
## The team leader's call on coming home with something important (owner, 2026-12-24): an object,
## a paper or a new address (TripFinds.IMPORTANT). It opens over the wormhole the team came
## through, before the team report, and its words open with the most important find and name every
## important one. The second team home may add its advice to get a Drone, with finds or without
## (DroneAdvice). No call for anything else, nor for the scripted first trip, whose finds the
## liaison's own call explains (ScriptedTrip). The call remembers its trip
## (ActiveConversation.trip), so it speaks with that team's leader whoever is out now. Call
## ring() only from SimSystem.tick().
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)

## The conversation of each important kind of find.
const CONVERSATIONS: Dictionary[String, StringName] = {
	TripFinds.OBJECT: &"conv_find_object",
	TripFinds.PAPER: &"conv_find_paper",
	TripFinds.ADDRESS: &"conv_find_address",
}


## True when [param conversation] is a leader's call on coming home.
static func is_call(conversation: StringName) -> bool:
	return conversation in CONVERSATIONS.values() or conversation in DroneAdvice.CONVERSATIONS


## The conversation for a team home with [param brought]; &"" when nothing is worth a call.
static func conversation_for(brought: Array[Dictionary]) -> StringName:
	for kind: String in TripFinds.IMPORTANT:
		if not TripFinds.of_kind(brought, kind).is_empty():
			return CONVERSATIONS[kind]
	return &""


## The leader of the team of [param page] calls when it brought something important or has
## advice to give (DroneAdvice); true when the call opened.
static func ring(state: GameState, page: TripPage) -> bool:
	if page == null:
		return false
	var advises: bool = DroneAdvice.is_due(state, page)
	var conversation: StringName = conversation_for(page.brought)
	if advises:
		conversation = DroneAdvice.conversation_for(page.brought)
	if conversation.is_empty():
		return false
	if not ConversationRules.start(state, conversation, &"wormhole", page.world_id):
		return false
	state.conversations.active.trip = page.number
	if advises:
		state.flags[DroneAdvice.GIVEN_FLAG] = true
	return true
