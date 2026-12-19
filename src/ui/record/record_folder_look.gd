class_name RecordFolderLook
extends RefCounted
## The location folder's paper (docs/content/m18-simple-record.md section 3): the manila cover, the
## sheets and the dark ink its labels are written in.
## Bible: docs/content/m18-simple-record.md section 3


## A flat sheet of [param colour] with [param margin] pixels inside.
static func paper(colour: Color, margin: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(3)
	box.set_content_margin_all(margin)
	return box


## Dark ink on paper for the folder's labels and Name field.
static func ink_theme() -> Theme:
	var ink := Theme.new()
	ink.set_color(&"font_color", &"Label", DeskPaint.INK)
	ink.set_color(&"font_color", &"LineEdit", DeskPaint.INK)
	ink.set_color(&"font_placeholder_color", &"LineEdit", DeskPaint.INK_DIM)
	ink.set_color(&"font_color", &"Button", DeskPaint.INK)
	ink.set_color(&"caret_color", &"LineEdit", DeskPaint.INK)
	for state: StringName in [&"normal", &"focus", &"read_only"]:
		var line := StyleBoxFlat.new()
		line.bg_color = Color(1, 1, 1, 0.35 if state == &"focus" else 0.0)
		line.border_color = DeskPaint.INK_DIM if state != &"focus" else RefPaint.AMBER
		line.border_width_bottom = 2
		line.set_content_margin_all(4)
		ink.set_stylebox(state, &"LineEdit", line)
	return ink
