class_name CallerRules
extends RefCounted
## The caller (act1-locations.md section 5): on day balance.caller_day, if no inhabitants have
## been reported, the base phone rings from no number. A calm voice reads seven glyphs and hangs
## up; WAYSTATION goes into the address book. Reporting inhabitants first cancels the call for
## good. The call is a pending phone contact of a pseudo-faction (no FactionDef): it never
## expires and a missed call costs nothing. Decided once: the flag is kept either way.
## Bible: docs/content/act1-locations.md section 5 (The caller)

## Id of the pending contact's faction; no FactionDef exists for it.
const CALLER_ID: StringName = &"caller_unknown"
## The conversation the call plays.
const CONVERSATION: StringName = &"conv_caller_waystation"
## Flag set once the call was rung or cancelled.
const DECIDED_FLAG: StringName = &"caller_decided"
## Finding id of an Inhabitants threat reported before M18, still read from older saves.
const INHABITANTS_FINDING: String = "threat_inhabitants"
## Translation key of the name the call goes by (call plate, dialogue header).
const NAME_KEY: StringName = &"FACTION_CALLER_UNKNOWN"


## True when some world has had its inhabitants reported to the government.
static func inhabitants_reported(state: GameState) -> bool:
	for world_id: StringName in state.worlds.reported.by_world:
		for finding: String in [ReportRules.INHABITANTS, INHABITANTS_FINDING]:
			if state.worlds.reported.paid_of(world_id, finding) != null:
				return true
	return false


## True when the call is still to be decided: not rung, not cancelled, and on or after the day.
static func is_due(state: GameState) -> bool:
	if state.flags.get(DECIDED_FLAG, false) == true:
		return false
	return TimeMath.day_index(state.clock.tick) >= state.balance.caller_day


## The daily check (called by FactionSystem.on_day): when due, either cancels for good (inhabitants
## reported) or queues the call. Returns true when the call was queued.
static func on_day(state: GameState) -> bool:
	if not is_due(state):
		return false
	state.flags[DECIDED_FLAG] = true
	if inhabitants_reported(state) or not state.conversation_defs.has(CONVERSATION):
		return false
	var contact := PendingContact.new()
	contact.faction = CALLER_ID
	contact.conversation = CONVERSATION
	contact.channel = &"phone"
	contact.since_tick = state.clock.tick
	state.factions.pending.append(contact)
	state.events.post(&"contact_pending", [CALLER_ID])
	return true


## The name of a pending contact's faction [param faction_id] when it is the caller, else "".
static func name_of(faction_id: StringName) -> String:
	if faction_id != CALLER_ID:
		return ""
	return String(TranslationServer.translate(NAME_KEY))


## True for a conversation that belongs to no faction (the caller's); a talk with one of our own
## teams has no faction either, but is no stranger's.
static func is_nameless(def: ConversationDef) -> bool:
	return def != null and def.faction.is_empty() and not TeamContactRules.is_team_talk(def.id)
