class_name ClockText
extends RefCounted
## The in-game date and time as the interface writes them (pure): on the Ring, on photos and in
## conversations.
## Bible: docs/content/interface-reference.md section 4


## "02 JAN 1997" for [param tick].
static func date_text(tick: int) -> String:
	var date: Dictionary = TimeMath.date_of(tick)
	var month: String = TranslationServer.translate("COMMAND_MONTH_%d" % date["month"])
	return "%02d %s %04d" % [date["day"], month.to_upper(), date["year"]]


## "07:01" for [param tick].
static func time_text(tick: int) -> String:
	var date: Dictionary = TimeMath.date_of(tick)
	return "%02d:%02d" % [date["hour"], date["minute"]]
