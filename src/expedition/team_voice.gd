class_name TeamVoice
extends RefCounted
## What a team leader says on the radio (owner, 2026-12-24): a hail is answered with a greeting
## of the leader's temper (PersonTemper) and a line about what matters most where the team is
## (someone hurt, people, danger, ruins, life, or nothing); a call for help and the answers to
## orders follow the temper too. The voice is chosen when the talk starts and kept with it and
## its transcript as "temper/situation/greeting", so the words read the same later.
## Pure rules; the texts are TEAM_VOICE_* and CONV_TEAM_*_<TEMPER>.
## Bible: docs/content/interface-rethink.md section 4 (How teams talk)

## Where a team is, the most pressing first; the names used in text keys and saves.
const SITUATIONS: Array[String] = ["hurt", "people", "danger", "ruins", "life", "quiet"]
## Greetings each temper has.
const GREETINGS: int = 2
## The hail's answer: a greeting and the situation.
const HAIL_KEY: StringName = &"CONV_TEAM_HAIL_1"
## Lines with one version for each temper.
const TEMPER_KEYS: Array[StringName] = [
	&"CONV_TEAM_CALL_1",
	&"CONV_TEAM_ACK_CARRY_ON",
	&"CONV_TEAM_ACK_COME_HOME",
	&"CONV_TEAM_ACK_STAY_LONGER",
	&"CONV_TEAM_ACK_COME_THROUGH",
	&"CONV_TEAM_ACK_HOLD_ON",
]


## The voice of [param plan]'s leader now in [param state], as saved; "" without a leader. The
## greeting changes with the hour.
static func of(state: GameState, plan: ExpeditionState) -> String:
	var leader: PersonState = state.staff.find_person(plan.leader_id)
	if leader == null:
		return ""
	var greeting: int = (state.clock.tick / 60) % GREETINGS + 1
	var temper: String = PersonTemper.NAMES[PersonTemper.of(leader)]
	return "%s/%s/%d" % [temper, situation(state, plan), greeting]


## What matters most where [param plan]'s team is (one of SITUATIONS).
static func situation(state: GameState, plan: ExpeditionState) -> String:
	for person_id: StringName in plan.member_ids():
		var person: PersonState = state.staff.find_person(person_id)
		if person != null and person.is_injured():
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
	return [StringName("%s_%s" % [key, temper])] if key in TEMPER_KEYS else [key]


## True when [param voice] is one of() can give.
static func is_voice(voice: String) -> bool:
	var parts: PackedStringArray = voice.split("/")
	if parts.size() != 3 or not parts[0] in PersonTemper.NAMES or not parts[1] in SITUATIONS:
		return false
	return parts[2].is_valid_int() and parts[2].to_int() in range(1, GREETINGS + 1)
