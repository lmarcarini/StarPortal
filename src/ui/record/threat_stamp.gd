class_name ThreatStamp
extends Control
## The folder's threat stamp (docs/content/m18-simple-record.md section 3): a rubber-stamp box with
## "THREAT LEVEL" over the one level a Survey learnt ("MODERATE") and three pips, inked from green
## (none) to red (high); "NOT SURVEYED" in dim ink, pips empty, before. Draws only.
## Bible: docs/content/m18-simple-record.md section 3

## Ink of each ThreatRules.Level, indexed by level.
const LEVEL_INKS: Array[Color] = [
	Color8(40, 120, 60),
	Color8(170, 125, 30),
	Color8(195, 95, 30),
	Color8(170, 42, 30),
]
const _SIZE: Vector2 = Vector2(210, 74)
const _PIPS: int = 3

## The level shown (ThreatRules.Level), -1 before a Survey.
var level: int = -1
var _words: String = ""


func _init() -> void:
	custom_minimum_size = _SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows [param shown] (-1 for none) with its words [param words].
func show_level(shown: int, words: String) -> void:
	level = shown
	_words = words
	queue_redraw()


## The words stamped ("MODERATE", "NOT SURVEYED").
func get_words() -> String:
	return _words


## The ink the stamp is drawn in.
func ink() -> Color:
	if level < 0:
		return DeskPaint.INK_DIM
	return LEVEL_INKS[clampi(level, 0, LEVEL_INKS.size() - 1)]


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


func _draw() -> void:
	var colour: Color = ink()
	var rect := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	draw_rect(rect, colour, false, 2.0)
	var caption: RefText = RefText.make(RefText.LABEL, 14, DeskPaint.INK_DIM, 2.0)
	caption.draw(self, Vector2(12, 20), tr(&"RECORD_THREAT_LEVEL"), "ls")
	var words: RefText = RefText.make(RefText.LABEL, 26, colour, 2.0)
	words.draw(self, Vector2(12, size.y - 14), _words, "ls")
	for index: int in _PIPS:
		var centre := Vector2(size.x - 18 - (_PIPS - 1 - index) * 16, 16)
		if level > index:
			draw_circle(centre, 5.0, colour)
		else:
			draw_arc(centre, 5.0, 0.0, TAU, 16, colour, 1.5)
