class_name ThreatStamp
extends Control
## The folder's threat stamp (docs/content/m18-simple-record.md section 3): the one level a Survey
## learnt ("MODERATE") as a tilted rubber stamp, inked from green (none) to red (high), with three
## pips beside it; "NOT SURVEYED" in dim ink with empty pips before. Draws only.
## Bible: docs/content/m18-simple-record.md section 3

## Ink of each ThreatRules.Level, indexed by level.
const LEVEL_INKS: Array[Color] = [
	Color8(40, 120, 60),
	Color8(200, 140, 40),
	Color8(214, 140, 50),
	Color8(170, 42, 30),
]
const _SIZE: Vector2 = Vector2(300, 70)
const _BOX: Rect2 = Rect2(4, 8, 192, 52)
const _TILT: float = 0.035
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


func _draw() -> void:
	var colour: Color = Color(ink(), 0.9)
	draw_set_transform(_BOX.get_center(), _TILT)
	var box := Rect2(-_BOX.size * 0.5, _BOX.size)
	draw_rect(box, colour, false, 3.0)
	draw_rect(box.grow(-5.0), Color(colour, 0.45), false, 1.0)
	var px: int = 30 if level >= 0 else 22
	var words: RefText = MissionSheetPaint.fitted(
		RefText.LABEL, px, colour, 3.0, _words, _BOX.size.x - 20.0
	)
	words.draw(self, Vector2(0, 2), _words, "mm")
	draw_set_transform(Vector2.ZERO)
	for index: int in _PIPS:
		var centre := Vector2(_BOX.end.x + 26 + index * 24, _BOX.get_center().y)
		if level > index:
			draw_circle(centre, 8.0, colour)
		else:
			draw_arc(centre, 8.0, 0.0, TAU, 20, colour, 2.0)
