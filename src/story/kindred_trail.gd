class_name KindredTrail
extends RefCounted
## The start of the optional Kindred story, up to its red herring: the dead city, behind the
## buried Ring whose address the Spine spells. Once the player
## reports that a human city stands there, the Committee's liaison rings
## balance.people_call_minutes later and closes the file: the people are extinct. The finds that
## do not fit (CLUES), if the report held them, are answers the player may give. Nothing changes
## the Committee's mind yet; DOUBT_FLAG remembers that the player said it.
## Call the changing functions only from Command.apply() or SimSystem.tick().
## Bible: docs/content/first-contact.md section 3 (step 2, the dead city)

## The dead city.
const CITY: StringName = &"world_barrow"
## Its lore finding that says people from Earth lived there.
const CITY_LORE: StringName = &"city"
## Its lore findings that say the people left before the fire.
const CLUES: Array[StringName] = [&"graves", &"seeds", &"carts"]
## Flag stamped with the tick the city was first reported.
const REPORTED_FLAG: StringName = &"dead_city_reported_tick"
## Flag (true) set when the Committee has read that report: the liaison's call waits for it.
const CALL_FLAG: StringName = &"dead_city_call_due"
## Flag (true) of a clue in the reports, followed by the clue's id.
const CLUE_FLAG_PREFIX: String = "dead_city_clue_"
## Flag (true) set by the conversation when the player points out a clue. A hook for the story's
## next steps.
const DOUBT_FLAG: StringName = &"dead_city_doubted"
## The liaison's conversation.
const CONVERSATION: StringName = &"conv_dead_city"


## Notes what a report just sent on [param world_id] (its [param lines]) told the Committee of the
## dead city: that it was human, the first time, and each clue.
static func on_report(
	state: GameState, world_id: StringName, lines: Array[ReportRules.Line]
) -> void:
	if world_id != CITY:
		return
	for line: ReportRules.Line in lines:
		var lore: StringName = StringName(line.finding.id.trim_prefix("lore:"))
		if lore == CITY_LORE and not state.flags.has(REPORTED_FLAG):
			state.flags[REPORTED_FLAG] = state.clock.tick
		elif lore in CLUES:
			state.flags[clue_flag(lore)] = true


## The flag that says clue [param lore_id] was reported.
static func clue_flag(lore_id: StringName) -> StringName:
	return StringName(CLUE_FLAG_PREFIX + String(lore_id))


## True while the liaison's call about the dead city should ring.
static func call_due(state: GameState) -> bool:
	return ReportCall.is_due(state, REPORTED_FLAG, CALL_FLAG, CONVERSATION)
