class_name DebriefParts
extends RefCounted
## The labels and glyphs the parts of the team report are made of. Presentation only.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)

## Width of the text columns, at UI scale 1.
const TEXT_WIDTH: float = 560.0


## A label called [param node_name] ("" for none) with [param text] at [param px] in [param ink].
static func label(node_name: String, text: String, px: int, ink: Color) -> Label:
	var made := Label.new()
	if not node_name.is_empty():
		made.name = node_name
	made.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	made.text = text
	var face: Font = RefText.LABEL if px >= 20 else RefText.LABEL_MEDIUM
	made.add_theme_font_override(&"font", face)
	made.add_theme_font_size_override(&"font_size", px)
	made.add_theme_color_override(&"font_color", ink)
	return made


## The small dim heading of a section, from the translation [param key].
static func heading(key: StringName) -> Label:
	var made: Label = label("", String(TranslationServer.translate(key)), 15, UiPalette.TEXT_DIM)
	made.add_theme_constant_override(&"outline_size", 0)
	return made


## [param made], wrapping at the text width.
static func wrapped(made: Label) -> Label:
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.custom_minimum_size.x = TEXT_WIDTH
	return made


## The icon [param id] in [param ink], [param side] wide and high.
static func glyph(id: StringName, ink: Color, side: float) -> Control:
	var made := Control.new()
	made.custom_minimum_size = Vector2(side, side)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.draw.connect(func() -> void: RefIcons.draw(made, id, Rect2(Vector2.ZERO, made.size), ink))
	return made


## The text of the label called [param node_name] under [param root], or "" (tests).
static func text_of(root: Node, node_name: String) -> String:
	var found: Label = root.find_child(node_name, true, false) as Label
	return "" if found == null else found.text
