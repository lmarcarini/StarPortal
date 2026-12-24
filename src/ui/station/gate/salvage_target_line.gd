class_name SalvageTargetLine
extends Button
## One line of the mission sheet's Salvage targets: a check circle (filled on the chosen line),
## the icon and the target's name, printed on paper; the chosen line is boxed.
## Bible: docs/content/m9-expeditions-first.md sections 3 and 5

## Size of a line, in pixels.
const SIZE: Vector2 = Vector2(304, 26)
## Left edge of the name.
const TEXT_X: float = 52.0
## Largest and smallest letter size: a long name shrinks to fit.
const FONT_SIZE: int = 17
const MIN_FONT_SIZE: int = 12

## True on the Search line: a magnifier in place of the crate.
var is_search: bool = false
## Translation key of the name.
var name_key: StringName = &""
## True on the line the draft holds.
var is_chosen: bool = false


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = SIZE
	RefKeyLook.clear_boxes(self)


## The name shown, in the current language, starting with a capital.
func shown_name() -> String:
	var words: String = tr(name_key)
	return words.left(1).to_upper() + words.substr(1)


## The letter size the name is drawn at.
func font_size() -> int:
	var px: int = FONT_SIZE
	while px > MIN_FONT_SIZE and _style(px).width(shown_name()) > size.x - TEXT_X - 6.0:
		px -= 1
	return px


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if is_chosen or is_hovered() or has_focus():
		draw_rect(rect, Color(RefPaint.INK, 0.1))
	if is_chosen:
		RefPaint.outline(self, rect, RefPaint.INK, 1.5)
	var middle := Vector2(15, size.y / 2.0)
	draw_arc(middle, 6.0, 0.0, TAU, 24, RefPaint.INK, 1.5, true)
	if is_chosen:
		draw_circle(middle, 3.5, RefPaint.INK)
	if is_search:
		draw_arc(Vector2(35.5, size.y / 2.0 - 1.5), 5.0, 0.0, TAU, 24, RefPaint.INK, 1.5, true)
		draw_line(
			Vector2(39, size.y / 2.0 + 2.0),
			Vector2(44, size.y / 2.0 + 7.0),
			RefPaint.INK,
			2.0,
			true
		)
	else:
		HardwareIcons.draw(self, &"crate", Rect2(28, size.y / 2.0 - 9.0, 18, 18), RefPaint.INK)
	_style(font_size()).draw(self, Vector2(TEXT_X, size.y / 2.0), shown_name(), "lm")


func _style(px: int) -> RefText:
	return RefText.make(RefText.LABEL, px, RefPaint.INK, 0.3)
