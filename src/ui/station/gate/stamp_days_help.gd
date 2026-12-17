class_name StampDaysHelp
extends Control
## An invisible hover area over the mission sheet's purpose stamp (owner playtest 2026-12-17):
## its card says where the trip's field days come from. The leader's role sets the purpose, the
## purpose sets the field days (ExpeditionState.PURPOSE_DAYS), a long stay doubles them; the
## team checks in once a day and comes home after the last day.
## Bible: docs/content/m9-expeditions-first.md section 4

var _card: HoverCard = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	position = MissionSheet.STAMP_RECT.position
	size = MissionSheet.STAMP_RECT.size
	_card = HoverCard.attach(self, "STATION_DAYS_HELP_NONE")


## Shows the help for [param purpose], with [param long_stay] doubling its days.
func show_for(purpose: int, long_stay: bool) -> void:
	if _card != null:
		_card.set_text(text(purpose, long_stay))


## The card's text for [param purpose] and [param long_stay].
static func text(purpose: int, long_stay: bool) -> String:
	if purpose == ExpeditionState.Purpose.NONE:
		return TranslationServer.translate(&"STATION_DAYS_HELP_NONE")
	var head: String = (
		TranslationServer
		. translate(&"STATION_DAYS_HELP")
		. format(
			{
				"purpose": TranslationServer.translate(PurposeLook.stamp_key(purpose)),
				"days": PurposeRules.days(purpose),
			}
		)
	)
	var lines: PackedStringArray = [head]
	if long_stay:
		lines.append(
			TranslationServer.translate(&"STATION_DAYS_HELP_LONG").format(
				{"days": PurposeRules.days(purpose, true)}
			)
		)
	lines.append(table())
	return "\n".join(lines)


## Every purpose with its field days: "SURVEY 1 · SCIENTIFIC 2 · ...".
static func table() -> String:
	var parts: PackedStringArray = []
	for purpose: int in range(1, ExpeditionState.PURPOSE_DAYS.size()):
		var name: String = TranslationServer.translate(PurposeLook.stamp_key(purpose))
		parts.append("%s %d" % [name, PurposeRules.days(purpose)])
	return " · ".join(parts)
