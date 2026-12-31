class_name DebriefDayText
extends RefCounted
## The words of one field day on the team report's first screen (DebriefDayRow): what happened, the
## check it asked for and who rolled it, and how it went. Reads an entry of TripPage.days; pure,
## translated with the TranslationServer so it stays static.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)


## True when field day [param entry] had an event with a check.
static func has_check(entry: Dictionary) -> bool:
	return FieldEvents.find(StringName(str(entry.get("event_id", "")))) != null


## True when the check of [param entry] failed.
static func is_failed(entry: Dictionary) -> bool:
	return has_check(entry) and str(entry.get("outcome", "")) != ExpeditionFieldDay.FINDING


## What happened: "Buried chamber", or "A quiet day.".
static func event(entry: Dictionary) -> String:
	if str(entry.get("outcome", "")) == TripPages.TURNED_BACK:
		return _tr(&"DEBRIEF_JOB_TURNED_BACK")
	var def: FieldEventDef = FieldEvents.find(StringName(str(entry.get("event_id", ""))))
	return _tr(&"RECORD_TRIP_QUIET") if def == null else _tr(StringName(def.text_key("TITLE")))


## The check and who rolled: "Engineer check: Dr Ana Reis", with "untrained" after the name of
## somebody of another profession.
static func check(entry: Dictionary) -> String:
	var def: FieldEventDef = FieldEvents.find(StringName(str(entry.get("event_id", ""))))
	if def == null:
		return ""
	var roller: String = str(entry.get("roller", ""))
	var key: StringName = &"DEBRIEF_CHECK"
	if roller.is_empty():
		key = &"DEBRIEF_CHECK_NOBODY"
	elif entry.get("untrained", false) == true:
		key = &"DEBRIEF_CHECK_UNTRAINED"
	return _tr(key).format({"role": PersonnelText.role_name(def.role), "name": roller})


## How the check went: "Passed", "Failed: day lost", "Failed: seriously hurt".
static func result(entry: Dictionary) -> String:
	return _tr(StringName("DEBRIEF_RESULT_" + str(entry.get("outcome", "")).to_upper()))


## The colour of the day: green passed, yellow a lost day or a light injury, red worse, dim quiet.
static func colour(entry: Dictionary) -> Color:
	if not has_check(entry):
		return UiPalette.RULE
	if not is_failed(entry):
		return UiPalette.GOOD
	var mild: bool = str(entry.get("outcome", "")) in ["wasted", "light"]
	return UiPalette.WARN if mild else UiPalette.ALARM


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
