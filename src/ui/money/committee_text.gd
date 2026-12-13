class_name CommitteeText
extends RefCounted
## Words the Committee's daily rhythm (docs/content/m27-daily-rhythm.md section 5) in the
## current locale: the Log and message lines of its warnings. Lines of older saves' Confidence
## entries (reports filed, the commendation) read as their plain reason.
## Bible: docs/content/m27-daily-rhythm.md section 5

## Line key of each committee_warning reason.
const WARNING_KEYS: Dictionary[StringName, StringName] = {
	&"red_days": &"COMMITTEE_WARN_RED_DAYS",
	&"would_bankrupt": &"COMMITTEE_WARN_WOULD_BANKRUPT",
}


## The Log (and message) line of a "committee" entry's [param args]: a warning.
static func log_line(args: Dictionary) -> String:
	var reason: String = str(args.get("reason", ""))
	var days: int = type_convert(args.get("days", 0), TYPE_INT)
	return warning_line(StringName(reason), days)


## The line of a committee_warning [param reason] with [param days_in_red]; an unknown reason
## (a removed one in an older save) gives "".
static func warning_line(reason: StringName, days_in_red: int) -> String:
	if not WARNING_KEYS.has(reason):
		return ""
	return _tr(WARNING_KEYS[reason]).format({"count": days_in_red})


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
