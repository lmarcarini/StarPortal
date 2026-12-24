class_name DroneAdvice
extends RefCounted
## How the player learns to scout with the Drone (owner, 2026-12-24). The leader of the second
## team to come home (the first after the scripted trip) says once that going in blind is
## dangerous and asks for a Survey Drone, unless its research is done or under way. The words
## are a leader's call (FindCall): when that team also brought something important, one call
## names it and then gives the advice. The Drone's research hands over its manual: where the bay
## goes, how to fly, and how to read the picture; a game where the research was done before the
## manual existed gets it on the next day. Call
## hand_manual() only from a SimSystem.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home), location-record.md
## section 4 (Step 2)

## Flag: the advice was given.
const GIVEN_FLAG: StringName = &"drone_advice_given"
## The Drone's manual, a document.
const MANUAL: StringName = &"doc_drone_manual"
## The advice alone, and after the trip's important finds.
const PLAIN: StringName = &"conv_drone_advice"
const WITH_FINDS: StringName = &"conv_drone_advice_finds"
const CONVERSATIONS: Array[StringName] = [PLAIN, WITH_FINDS]


## True when the leader of [param page], just home, should give the advice.
static func is_due(state: GameState, page: TripPage) -> bool:
	if state.flags.get(ScriptedTrip.DONE_FLAG, false) != true:
		return false
	if state.flags.get(GIVEN_FLAG, false) == true or _is_underway(state):
		return false
	if page.people.is_empty():
		return false
	return state.staff.find_person(StringName(str(page.people[0]["id"]))) != null


## The conversation that gives the advice for a team home with [param brought].
static func conversation_for(brought: Array[Dictionary]) -> StringName:
	return PLAIN if TripFinds.important(brought).is_empty() else WITH_FINDS


## Hands over the manual when the Drone's research is done and the Archive lacks it.
static func hand_manual(state: GameState) -> void:
	if state.archive.has_document(MANUAL):
		return
	if state.research.is_done(DroneRules.SURVEY_RESEARCH):
		DeliverDocumentCommand.deliver(state, MANUAL)


## True when the Drone is known, or its research is running or queued.
static func _is_underway(state: GameState) -> bool:
	if DroneRules.is_known(state):
		return true
	var research: StringName = DroneRules.SURVEY_RESEARCH
	if not state.research.room_running(research).is_empty():
		return true
	return not state.research.room_queuing(research).is_empty()
