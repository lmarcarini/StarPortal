class_name CallerPlace
extends RefCounted
## Where somebody on the portrait window is, so the picture behind them matches (owner,
## 2026-12-24): a team or an alien on the world they call from (the leader at a FirstMeeting
## too), a leader who has just come home in the Gate hall, and a speaker with a place of their
## own (PortraitDef.place) always there. A place is one of PortraitDef.PLACES, a world's id, or
## &"" when it is not known.
## Pure static; reads the state, never changes it.
## Bible: docs/content/portraits.md ("Places behind a caller")

## The Gate hall of the base.
const HALL: StringName = &"hall"


## Where [param speaker] is in the conversation open now.
static func of(state: GameState, speaker: SpeakerDef) -> StringName:
	var active: ActiveConversation = state.conversations.active
	if speaker != null:
		var portrait: PortraitDef = state.portrait_defs.get(speaker.portrait)
		if portrait != null and not portrait.place.is_empty():
			return portrait.place
	if active == null:
		return &""
	var home: bool = active.trip > 0 and not FirstMeeting.is_meeting(active.conversation)
	return HALL if home else active.world


## The first speaker of the conversation open now, or null.
static func first_speaker(state: GameState) -> SpeakerDef:
	var def: ConversationDef = ConversationRules.active_def(state)
	if def == null or def.speakers().is_empty():
		return null
	return state.speaker_defs.get(def.speakers()[0])
