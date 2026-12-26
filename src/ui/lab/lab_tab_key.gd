class_name LabTabKey
extends RefKey
## One discipline tab of the Lab (interface-reference.md section 9, lab_tabs): the discipline's
## symbol and name in plain words over the cork, lit with a line under them when shown, and a red
## dot while the discipline has NEW projects.
## Bible: docs/content/interface-reference.md section 9

const HEIGHT: float = 46.0
const TEXT_LEFT: float = 38.0
const _PX: int = 27

## The discipline.
var discipline: StringName = &""
## Whether the discipline has NEW projects (red dot).
var has_new: bool = false:
	set(value):
		has_new = value
		queue_redraw()

var _text: String = ""


func _init() -> void:
	super()
	size = Vector2(120, HEIGHT)


## Shows [param of] with its translated name.
func show_discipline(of: StringName) -> void:
	discipline = of
	name = String(of)
	_text = LabText.discipline_name(of)
	size = Vector2(TEXT_LEFT + _style(RefPaint.TEXT).width(_text) + 14.0, HEIGHT)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and discipline != &"":
		show_discipline(discipline)


## The name drawn, for tests.
func get_name_text() -> String:
	return _text


func _style(ink: Color) -> RefText:
	return RefText.make(RefText.LABEL, _PX, ink, 1.0)


func _draw() -> void:
	var lit: bool = style == RefPaint.KeyStyle.AMBER
	var ink: Color = RefPaint.AMBER_HI if lit or is_hovered() else Color(RefPaint.TEXT, 0.75)
	RefIcons.draw(self, LabText.icon_of(discipline), Rect2(0, 8, 28, 28), ink)
	_style(ink).draw_soft(self, Vector2(TEXT_LEFT, 22), _text, "lm")
	if lit:
		draw_rect(Rect2(0, HEIGHT - 5.0, size.x - 14.0, 3), RefPaint.AMBER)
	if has_new:
		draw_circle(Vector2(size.x - 5, 10), 6.0, Color8(214, 52, 38), true, -1.0, true)
	if has_focus(true):
		RefPaint.outline(self, Rect2(-6, 0, size.x + 6, HEIGHT), RefPaint.AMBER_HI, 2.0)
