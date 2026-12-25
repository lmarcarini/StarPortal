class_name FirstMeeting
extends RefCounted
## The first meeting with a people who can only be met face to face (owner, 2026-12-24): a hail
## gets an answer but does not meet them, and the first Contact team on one of their worlds
## does. The leader's call opens once the team has walked through ([constant WALK_TICKS]), over
## the wormhole it went by, and asks what to do. When that wormhole is already closed, the same
## call opens the next time the Ring is open to that world: when the base dials it, or when the
## team comes home. It plays once. Call ring() only from SimSystem.tick().
## Design: docs/content/first-contact.md section 2

## The conversation of each people's first meeting.
const CONVERSATIONS: Dictionary[StringName, StringName] = {
	&"faction_ushen": &"conv_ushen_meeting",
}
## Minutes after the team is sent before its leader calls, so the walk up the ramp is seen.
const WALK_TICKS: int = 10
## Source id of what the meeting puts on the record.
const SOURCE: StringName = &"team"


## True when [param conversation] is a first meeting (the team leader speaks in it).
static func is_meeting(conversation: StringName) -> bool:
	return conversation in CONVERSATIONS.values()


## True while [param faction] can only be met face to face and has not been met.
static func in_person(state: GameState, faction: StringName) -> bool:
	return CONVERSATIONS.has(faction) and not state.factions.met.has(faction)


## The leader of team [param number], on a Contact trip ([param purpose]) to
## [param world_id], calls about the people standing there: they are met and on the record.
## False when nobody there is met this way, the meeting has played, or the Ring is not open to
## that world.
static func ring(state: GameState, world_id: StringName, purpose: int, number: int) -> bool:
	if purpose != ExpeditionState.Purpose.CONTACT or state.galaxy == null:
		return false
	var record: WorldRecord = state.galaxy.get_world(world_id)
	var faction: StringName = &"" if record == null else record.controller
	var conversation: StringName = CONVERSATIONS.get(faction, &"")
	if conversation.is_empty() or state.conversations.count.get(conversation, 0) > 0:
		return false
	if state.gate.mode != GateState.RingMode.LOCKED or state.gate.connected_world_id != world_id:
		return false
	if not ConversationRules.start(state, conversation, &"wormhole", world_id):
		return false
	state.conversations.active.trip = number
	FactionRules.meet(state, faction)
	note_people(state, world_id, SOURCE)
	return true


## Puts living people on [param world_id]'s record as found by [param source], so they can be
## reported. Nothing when none live there.
static func note_people(state: GameState, world_id: StringName, source: StringName) -> void:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null or facts.life != WorldDef.Life.PEOPLE:
		return
	var fact: WorldReport.Fact = WorldReport.Fact.INHABITANTS
	WorldProgress.raise_fact(
		state, WorldProgress.FactChange.create(world_id, fact, WorldReport.Confidence.GOOD, source)
	)
