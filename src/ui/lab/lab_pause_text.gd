class_name LabPauseText
extends RefCounted
## Words for why a research building stands still (ResearchPause): a short form for tiles,
## benches and the room card ("staff resting"), and a sentence for the Lab's panel that also
## says when or how the work goes on. Pure: reads the state, never changes it.
## Bible: docs/content/interface-reference.md section 9

## Short form of each reason.
const SHORT_KEYS: Dictionary[ResearchPause.Reason, StringName] = {
	ResearchPause.Reason.DAMAGED: &"LAB_DAMAGED",
	ResearchPause.Reason.NO_POWER: &"LAB_NO_POWER",
	ResearchPause.Reason.INTRUDERS: &"LAB_PAUSE_INTRUDERS",
	ResearchPause.Reason.REQUIREMENT: &"LAB_PAUSE_REQUIREMENT",
	ResearchPause.Reason.NO_STAFF: &"LAB_NO_STAFF",
	ResearchPause.Reason.ON_THE_WAY: &"LAB_PAUSE_ON_THE_WAY",
	ResearchPause.Reason.RESTING: &"LAB_PAUSE_RESTING",
	ResearchPause.Reason.CALLED: &"LAB_PAUSE_CALLED",
	ResearchPause.Reason.INJURED: &"LAB_PAUSE_INJURED",
	ResearchPause.Reason.AWAY: &"LAB_PAUSE_AWAY",
	ResearchPause.Reason.NO_WAY_IN: &"LAB_PAUSE_NO_WAY_IN",
}
## The panel's sentence for each reason.
const WHY_KEYS: Dictionary[ResearchPause.Reason, StringName] = {
	ResearchPause.Reason.DAMAGED: &"LAB_WHY_DAMAGED",
	ResearchPause.Reason.NO_POWER: &"LAB_WHY_NO_POWER",
	ResearchPause.Reason.INTRUDERS: &"LAB_WHY_INTRUDERS",
	ResearchPause.Reason.REQUIREMENT: &"LAB_WHY_REQUIREMENT",
	ResearchPause.Reason.NO_STAFF: &"LAB_WHY_NO_STAFF",
	ResearchPause.Reason.ON_THE_WAY: &"LAB_WHY_ON_THE_WAY",
	ResearchPause.Reason.RESTING: &"LAB_WHY_RESTING",
	ResearchPause.Reason.CALLED: &"LAB_WHY_CALLED",
	ResearchPause.Reason.INJURED: &"LAB_WHY_INJURED",
	ResearchPause.Reason.AWAY: &"LAB_WHY_AWAY",
	ResearchPause.Reason.NO_WAY_IN: &"LAB_WHY_NO_WAY_IN",
}


## "staff resting" for [param reason], or "" for NONE.
static func short(reason: ResearchPause.Reason) -> String:
	return "" if reason == ResearchPause.Reason.NONE else _tr(SHORT_KEYS[reason])


## "Paused: the staff are resting. They work from 06:00 to 22:00." for the running
## [param def], or "" while it moves or does not run.
static func why(state: GameState, def: ResearchDef) -> String:
	var room: RoomState = state.base.find_room(ResearchRules.running_at(state, def.id))
	if room == null:
		return ""
	var reason: ResearchPause.Reason = ResearchPause.of_bench(state, room.id)
	if reason == ResearchPause.Reason.NONE:
		return ""
	return (
		_tr(WHY_KEYS[reason])
		. format(
			{
				"need": ResearchText.lock_reason(state, def),
				"role": PersonnelText.role_name(StaffRules.slot_role(state, room)),
				"from": "%02d:00" % ShiftRules.MORNING_HOUR,
				"to": "%02d:00" % ShiftRules.NIGHT_HOUR,
			}
		)
	)


static func _tr(key: StringName) -> String:
	return TranslationServer.translate(key)
