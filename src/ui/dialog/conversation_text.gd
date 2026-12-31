class_name ConversationText
extends RefCounted
## Words of the conversation panel in the current locale: a line ("Elder: Welcome."), a
## speaker's name and title (from the SpeakerDef), a choice (with its reason when locked) and
## the header naming the faction.
## Bible: docs/content/m4-core-systems.md section 3, docs/content/dialogue-screen.md sections 1
## and 3

## Text key of each channel's strip label.
const CHANNEL_KEYS: Dictionary[StringName, StringName] = {
	&"wormhole": &"DIALOG_CHANNEL_RING",
	&"incoming": &"DIALOG_CHANNEL_INCOMING",
	&"phone": &"DIALOG_CHANNEL_PHONE",
}
## Smallest contrast a speaker's name may have against its ground (WCAG AA).
const MIN_CONTRAST: float = 4.5


## "Speaker: text" for the Line [param node] (just the text without a speaker), with the
## speaker's name from [param state]'s SpeakerDefs.
static func line(state: GameState, node: ConversationNodeDef) -> String:
	return _spoken(node, speaker_name(state, node.speaker), text(state, node))


## The words of the Line [param node] in the open conversation: locations by the name the player
## reads, what the team brought in a leader's call (DebriefFinds.TOKEN), and a team leader's
## own way of saying it (TeamVoice).
static func text(state: GameState, node: ConversationNodeDef) -> String:
	var active: ActiveConversation = state.conversations.active
	if active == null:
		return _filled(state, node, 0, "")
	return _filled(state, node, active.trip, active.voice)


## As [method line], in the saved transcript [param record]: the team leader is the name kept
## with the transcript, never the leader of the team out now; without one (an older save), the
## speaker's general name.
static func saved_line(
	state: GameState, node: ConversationNodeDef, record: TranscriptRecord
) -> String:
	var words: String = _filled(state, node, record.trip, record.voice)
	if node.speaker == TeamContactRules.LEADER_SPEAKER and not record.leader.is_empty():
		return _spoken(node, record.leader, words)
	return _spoken(node, _defined_name(state, node.speaker), words)


## The name of speaker [param speaker_id]; the id itself when it has no SpeakerDef. The team
## leader speaker is named from the roster while a team is out.
static func speaker_name(state: GameState, speaker_id: StringName) -> String:
	if speaker_id == TeamContactRules.LEADER_SPEAKER:
		var leader: String = TeamContactRules.leader_name(state)
		if not leader.is_empty():
			return leader
	return _defined_name(state, speaker_id)


## The title of speaker [param speaker_id]; "" when none. The team leader's adds the day of
## the mission ("Threshold team · 2/3").
static func speaker_title(state: GameState, speaker_id: StringName) -> String:
	var def: SpeakerDef = state.speaker_defs.get(speaker_id)
	var active: ActiveConversation = state.conversations.active
	var away: bool = state.expedition.is_out() and (active == null or active.trip == 0)
	if speaker_id == TeamContactRules.LEADER_SPEAKER and def != null and away:
		var plan: ExpeditionState = state.expedition
		return (
			"%s · %d/%d"
			% [LocationName.fill(_tr(def.title_key)), plan.day_results.size(), plan.days()]
		)
	return "" if def == null or def.title_key.is_empty() else LocationName.fill(_tr(def.title_key))


## "n. answer", or "n. answer (reason)" when [param choice] (from ConversationRules.choices)
## is locked; [param number] is its place in the list, from 1.
static func choice(choice: Dictionary, number: int) -> String:
	var key: StringName = choice["text_key"]
	var text: String = "%d. %s" % [number, _tr(key)]
	var value: Variant = choice.get("reason")
	if not choice["enabled"] and value is ConditionDef:
		var reason: ConditionDef = value
		text += " (%s)" % StoryText.reason(reason)
	return text


## The header: the faction's name, from [param state]'s definitions.
static func header(state: GameState, conversation: ConversationDef) -> String:
	if conversation == null:
		return ""
	if CallerRules.is_nameless(conversation):
		return _tr(CallerRules.NAME_KEY)
	if TeamContactRules.is_team_talk(conversation.id):
		return _defined_name(state, TeamContactRules.LEADER_SPEAKER)
	if FirstMeeting.in_person(state, conversation.faction):
		return _tr(&"FACTION_UNKNOWN")
	var faction: FactionDef = state.faction_defs.get(conversation.faction)
	return String(conversation.faction) if faction == null else _tr(faction.name_key)


## The dialogue screen's channel: "TRANSMISSION · RING · LINTEL", "INCOMING WORMHOLE ·
## LINTEL" or "SECURE LINE · EARTH".
static func channel(state: GameState, active: ActiveConversation) -> String:
	var world: String = (
		"" if active.world.is_empty() else AddressBookText.name_of_world(active.world, state)
	)
	var key: StringName = CHANNEL_KEYS.get(active.channel, &"DIALOG_CHANNEL_RING")
	var def: ConversationDef = state.conversation_defs.get(active.conversation)
	if active.channel == &"incoming" and TeamContactRules.is_team_talk(active.conversation):
		key = &"DIALOG_CHANNEL_TEAM"
	elif CallerRules.is_nameless(def):
		key = &"DIALOG_CHANNEL_CALLER"
	return _tr(key).format({"world": world.to_upper()})


## "ALIGNMENT  Neutral"; "" when [param faction_id] is empty or unknown (the player's side).
static func standing(state: GameState, faction_id: StringName) -> String:
	var faction: FactionDef = state.faction_defs.get(faction_id)
	if faction == null:
		return ""
	var attitude: String = _tr(FactionRules.attitude_key(FactionRules.attitude(state, faction_id)))
	return _tr(&"DIALOG_ALIGNMENT").format({"attitude": attitude})


## The accent of [param faction_id] made readable on [param ground]: the faction's colour
## when it reaches 4.5:1, else lightened towards the body text until it does (the body text
## when nothing else works). The player's side and unknown factions use the dim text.
static func readable_accent(state: GameState, faction_id: StringName, ground: Color) -> Color:
	var faction: FactionDef = state.faction_defs.get(faction_id)
	var accent: Color = UiPalette.TEXT_DIM if faction == null else faction.accent
	for step: int in 11:
		var tried: Color = accent.lerp(UiPalette.TEXT, step / 10.0)
		if UiPalette.contrast(tried, ground) >= MIN_CONTRAST:
			return tried
	return UiPalette.TEXT


static func _spoken(node: ConversationNodeDef, speaker: String, words: String) -> String:
	if node.speaker.is_empty():
		return words
	return _tr(&"CONV_LINE").format({"speaker": speaker, "text": words})


static func _filled(
	state: GameState, node: ConversationNodeDef, trip: int, voice: String
) -> String:
	var words: PackedStringArray = []
	for key: StringName in TeamVoice.keys(node.text_key, voice):
		words.append(_tr(key))
	return DebriefFinds.fill(LocationName.fill(" ".join(words)), trip, state)


static func _defined_name(state: GameState, speaker_id: StringName) -> String:
	var def: SpeakerDef = state.speaker_defs.get(speaker_id)
	return String(speaker_id) if def == null else _tr(def.name_key)


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
