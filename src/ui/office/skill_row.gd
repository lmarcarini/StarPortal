class_name SkillRow
extends Control
## A person's skill as a row of diamonds ([SkillMarks]) in a line of a list or a page. The hover
## gives it as a number.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## The level shown.
var skill: int = 0:
	set(value):
		skill = value
		queue_redraw()
var _half: float = 8.0


## A row whose diamonds are [param half] wide from their middle.
static func make(half: float) -> SkillRow:
	var made := SkillRow.new()
	made._half = half
	made.custom_minimum_size = Vector2(ceilf(SkillMarks.width(half)) + 2.0, half * 2.0 + 4.0)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	return made


func _draw() -> void:
	SkillMarks.draw(self, Vector2(1.0, size.y * 0.5), skill, _half, DeskPaint.INK)
