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


## A label in [param base] at [param px] pixels, tracked by [param spacing], in [param ink].
static func label(base: Font, px: int, ink: Color, spacing: int = 0) -> Label:
	var made := Label.new()
	var face := FontVariation.new()
	face.base_font = base
	face.spacing_glyph = spacing
	made.add_theme_font_override(&"font", face)
	made.add_theme_font_size_override(&"font_size", px)
	made.add_theme_color_override(&"font_color", ink)
	return made


## A small tracked caption ("THREAT LEVEL"), dim.
static func caption(key: StringName) -> Label:
	var made: Label = label(RefText.LABEL, 15, DeskPaint.INK_DIM, 3)
	made.text = key
	made.uppercase = true
	return made


## A thin rule across the page.
static func rule() -> Control:
	var line := ColorRect.new()
	line.color = Color(DeskPaint.INK, 0.15)
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line
