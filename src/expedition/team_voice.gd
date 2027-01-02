class_name TeamVoice
extends RefCounted
## What a team leader says on the radio (owner, 2026-12-24): a hail is answered with a greeting
## of the leader's temper (PersonTemper) and a line about what matters most where the team is
## (someone critical or dead, someone hurt, people, danger, ruins, life, or nothing); a call for
## help and the answers to orders follow the temper too. The voice is chosen when the talk starts
## and kept with it and its transcript as "temper/situation/greeting" (and "/event" on a call about
## trouble), so the words read the same later.
## Pure rules; the texts are TEAM_VOICE_* and CONV_TEAM_*_<TEMPER>.
## Bible: docs/content/interface-rethink.md section 4 (How teams talk)

## Where a team is, the most pressing first; the names used in text keys and saves.
const SITUATIONS: Array[String] = [
	"critical", "dead", "hurt", "people", "danger", "ruins", "life", "quiet"
]
## How a leader looks in each of them, answering a hail (ConversationNodeDef.MOODS).
const HAIL_MOODS: Dictionary[String, StringName] = {
	"critical": &"worried",
	"dead": &"sad",
	"hurt": &"worried",
	"people": &"surprised",
	"danger": &"wary",
	"ruins": &"pleased",
	"life": &"pleased",
	"quiet": &"neutral",
}
## Greetings each temper has.
const GREETINGS: int = 2
## The hail's answer: a greeting and the situation.
const HAIL_KEY: StringName = &"CONV_TEAM_HAIL_1"
## The opening of a call about trouble: a temper line and what is happening.
const TROUBLE_KEY: StringName = &"CONV_TEAM_TROUBLE_1"
## The same opening when the team opened its own Ring to call.
const TROUBLE_CALL_KEY: StringName = &"CONV_TEAM_TROUBLE_CALL_1"
## Lines with one version for each temper.
const TEMPER_KEYS: Array[StringName] = [
	&"CONV_TEAM_CALL_1",
	&"CONV_TEAM_ACK_CARRY_ON",
	&"CONV_TEAM_ACK_COME_HOME",
	&"CONV_TEAM_ACK_STAY_LONGER",
	&"CONV_TEAM_ACK_COME_THROUGH",
	&"CONV_TEAM_ACK_HOLD_ON",
	&"CONV_TEAM_ACK_WAIT_OUT",
	&"CONV_TEAM_ACK_LEAVE_IT",
	&"CONV_TEAM_ACK_TAKE_RISK",
]


## The voice of [param plan]'s leader now in [param state], as saved; "" without a leader. The
## greeting changes with the hour.
static func of(state: GameState, plan: ExpeditionState) -> String:
	var team: Array[PersonState] = TeamHealth.living(state, plan)
	if team.is_empty():
		return ""
	var leader: PersonState = team[0]
	var greeting: int = (state.clock.tick / 60) % GREETINGS + 1
	var temper: String = PersonTemper.NAMES[PersonTemper.of(leader)]
	return "%s/%s/%d" % [temper, situation(state, plan), greeting]


## [param voice] in a call about the field event [param event_id].
static func about(voice: String, event_id: StringName) -> String:
	return "" if voice.is_empty() else "%s/%s" % [voice, event_id]


## What matters most where [param plan]'s team is (one of SITUATIONS).
static func situation(state: GameState, plan: ExpeditionState) -> String:
	if not CriticalRules.critical(state, plan).is_empty():
		return "critical"
	if not CriticalRules.dead(state, plan).is_empty():
		return "dead"
	if not TeamHealth.hurt(state, plan).is_empty():
		return "hurt"
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, plan.world_id)
	if facts == null:
		return "quiet"
	if facts.life == WorldDef.Life.PEOPLE:
		return "people"
	if ThreatRules.highest_level(facts) == ThreatRules.Level.HIGH:
		return "danger"
	if facts.structures > WorldDef.Structures.NONE:
		return "ruins"
	return "life" if facts.life > WorldDef.Life.NONE else "quiet"


## The text keys spoken for the line [param key] in [param voice], in order: [param key] alone
## when it has no other version or the voice is empty or unreadable (an older save).
static func keys(key: StringName, voice: String) -> Array[StringName]:
	var parts: PackedStringArray = voice.split("/")
	if not is_voice(voice):
		return [key]
	var temper: String = parts[0].to_upper()
	if key == HAIL_KEY:
		return [
			StringName("TEAM_VOICE_OPEN_%s_%s" % [parts[2], temper]),
			StringName("TEAM_VOICE_%s_%s" % [parts[1].to_upper(), temper]),
		]
	if key in [TROUBLE_KEY, TROUBLE_CALL_KEY]:
		var opening := StringName("%s_%s" % [key, temper])
		if parts.size() < 4:
			return [opening]
		return [opening, StringName("FIELD_EVENT_%s_RADIO" % parts[3].to_upper())]
	return [StringName("%s_%s" % [key, temper])] if key in TEMPER_KEYS else [key]


## The mood of the line [param key] said in [param voice]: a hail's answer goes by where the team
## is; any other keeps its own, [param mood].
static func mood_of(key: StringName, voice: String, mood: StringName) -> StringName:
	if key != HAIL_KEY or not is_voice(voice):
		return mood
	return HAIL_MOODS[voice.split("/")[1]]


## True when [param voice] is one of() can give.
static func is_voice(voice: String) -> bool:
	var parts: PackedStringArray = voice.split("/")
	if parts.size() == 4 and FieldEvents.find(StringName(parts[3])) == null:
		return false
	if (
		not parts.size() in [3, 4]
		or not parts[0] in PersonTemper.NAMES
		or not parts[1] in SITUATIONS
	):
		return false
	return parts[2].is_valid_int() and parts[2].to_int() in range(1, GREETINGS + 1)
