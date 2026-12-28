class_name DeskTheme
extends RefCounted
## The theme of controls that lie on paper on the Office desk (the Personnel and Documents
## folders): dark ink, typed bodies, paper keys with an amber one for the main action, manila
## divider tabs, thin ink scroll bars, and tooltips on paper. One shared Theme, built once.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Button variation of a folder's main action (Assign, Hire).
const AMBER_KEY: StringName = &"DeskAmberKey"
## Button variation of a photo clipped to a page: a white mat round the picture.
const PHOTO: StringName = &"DeskPhoto"
## Button variation of a filter key over a list: small, dark while chosen.
const CHIP: StringName = &"DeskChip"

const _KEY: Color = Color8(250, 246, 232)
const _KEY_EDGE: Color = Color8(150, 140, 116)
const _AMBER: Color = Color8(236, 168, 48)
const _AMBER_EDGE: Color = Color8(120, 74, 10)
const _TAB_BACK: Color = Color8(176, 148, 98)

static var _paper: Theme = null


## The shared paper theme.
static func paper() -> Theme:
	if _paper == null:
		_paper = Theme.new()
		_add_text(_paper)
		_add_keys(_paper)
		_add_tabs(_paper)
		_add_menu(_paper)
		_add_scroll(_paper)
	return _paper


static func _add_text(theme: Theme) -> void:
	theme.set_font(&"font", &"Label", RefText.LABEL_MEDIUM)
	theme.set_font_size(&"font_size", &"Label", 17)
	theme.set_color(&"font_color", &"Label", DeskPaint.INK)
	theme.set_color(&"font_color", &"TooltipLabel", DeskPaint.INK)
	theme.set_stylebox(&"panel", &"TooltipPanel", _box(DeskPaint.SHEET, DeskPaint.INK_DIM, 8, 5))
	var slant := FontVariation.new()
	slant.base_font = RefText.MONO
	slant.variation_transform = Transform2D(Vector2(1, 0.2), Vector2(0, 1), Vector2.ZERO)
	theme.set_font(&"normal_font", &"RichTextLabel", RefText.MONO)
	theme.set_font(&"bold_font", &"RichTextLabel", RefText.MONO_BOLD)
	theme.set_font(&"italics_font", &"RichTextLabel", slant)
	for font_size: StringName in [&"normal_font_size", &"bold_font_size", &"italics_font_size"]:
		theme.set_font_size(font_size, &"RichTextLabel", 16)
	theme.set_color(&"default_color", &"RichTextLabel", DeskPaint.INK)
	theme.set_constant(&"line_separation", &"RichTextLabel", 4)


static func _add_keys(theme: Theme) -> void:
	for type: StringName in [&"Button", &"OptionButton"]:
		_add_key(theme, type, _KEY, _KEY_EDGE)
	for type: StringName in [AMBER_KEY, PHOTO, CHIP]:
		theme.set_type_variation(type, &"Button")
	_add_key(theme, AMBER_KEY, _AMBER, _AMBER_EDGE)
	_add_key(theme, PHOTO, Color8(244, 242, 234), Color8(200, 194, 176))
	theme.set_color(&"font_color", PHOTO, DeskPaint.INK_DIM)
	_add_chip(theme)


static func _add_chip(theme: Theme) -> void:
	_add_key(theme, CHIP, _KEY, _KEY_EDGE)
	theme.set_font_size(&"font_size", CHIP, 17)
	theme.set_stylebox(&"normal", CHIP, _box(Color(_KEY, 0.4), _KEY_EDGE, 10, 4))
	theme.set_stylebox(&"hover", CHIP, _box(_KEY, DeskPaint.INK_DIM, 10, 4))
	for state: StringName in [&"pressed", &"hover_pressed"]:
		theme.set_stylebox(state, CHIP, _box(DeskPaint.INK, DeskPaint.INK, 10, 4))
	for colour: StringName in [&"font_pressed_color", &"font_hover_pressed_color"]:
		theme.set_color(colour, CHIP, DeskPaint.SHEET)


static func _add_key(theme: Theme, type: StringName, fill: Color, edge: Color) -> void:
	theme.set_font(&"font", type, RefText.LABEL)
	theme.set_font_size(&"font_size", type, 18)
	theme.set_stylebox(&"normal", type, _box(fill, edge, 12, 7))
	theme.set_stylebox(&"hover", type, _box(fill.lightened(0.25), DeskPaint.INK_DIM, 12, 7))
	theme.set_stylebox(&"pressed", type, _box(fill.darkened(0.12), DeskPaint.INK, 12, 7))
	theme.set_stylebox(&"hover_pressed", type, _box(fill.darkened(0.06), DeskPaint.INK, 12, 7))
	theme.set_stylebox(&"disabled", type, _box(Color(fill, 0.35), Color(edge, 0.5), 12, 7))
	var focus: StyleBoxFlat = _box(Color.TRANSPARENT, RefPaint.AMBER_HI.darkened(0.25), 12, 7)
	focus.draw_center = false
	focus.set_expand_margin_all(3)
	theme.set_stylebox(&"focus", type, focus)
	for colour: StringName in [
		&"font_color",
		&"font_hover_color",
		&"font_pressed_color",
		&"font_focus_color",
		&"font_hover_pressed_color"
	]:
		theme.set_color(colour, type, DeskPaint.INK)
	theme.set_color(&"font_disabled_color", type, Color(DeskPaint.INK, 0.45))


static func _add_tabs(theme: Theme) -> void:
	theme.set_font(&"font", &"TabBar", RefText.make(RefText.LABEL, 18, DeskPaint.INK, 2).get_font())
	theme.set_font_size(&"font_size", &"TabBar", 18)
	theme.set_constant(&"h_separation", &"TabBar", 6)
	theme.set_stylebox(&"tab_selected", &"TabBar", _tab(DeskPaint.MANILA))
	theme.set_stylebox(&"tab_unselected", &"TabBar", _tab(_TAB_BACK))
	theme.set_stylebox(&"tab_hovered", &"TabBar", _tab(_TAB_BACK.lightened(0.15)))
	var focus: StyleBoxFlat = _box(Color.TRANSPARENT, RefPaint.AMBER_HI, 0, 0)
	focus.draw_center = false
	theme.set_stylebox(&"tab_focus", &"TabBar", focus)
	theme.set_color(&"font_selected_color", &"TabBar", DeskPaint.INK)
	theme.set_color(&"font_unselected_color", &"TabBar", Color(DeskPaint.INK, 0.8))
	theme.set_color(&"font_hovered_color", &"TabBar", DeskPaint.INK)


static func _add_menu(theme: Theme) -> void:
	theme.set_stylebox(&"panel", &"PopupMenu", _box(DeskPaint.SHEET, DeskPaint.INK_DIM, 8, 8))
	theme.set_stylebox(&"hover", &"PopupMenu", _box(_AMBER, _AMBER_EDGE, 4, 2))
	theme.set_font(&"font", &"PopupMenu", RefText.LABEL_MEDIUM)
	theme.set_font_size(&"font_size", &"PopupMenu", 18)
	for colour: StringName in [&"font_color", &"font_hover_color"]:
		theme.set_color(colour, &"PopupMenu", DeskPaint.INK)


static func _add_scroll(theme: Theme) -> void:
	theme.set_stylebox(&"panel", &"ScrollContainer", StyleBoxEmpty.new())
	theme.set_stylebox(&"scroll", &"VScrollBar", _bar(Color(0, 0, 0, 0.10)))
	theme.set_stylebox(&"scroll_focus", &"VScrollBar", _bar(Color(0, 0, 0, 0.16)))
	theme.set_stylebox(&"grabber", &"VScrollBar", _bar(DeskPaint.INK_DIM))
	theme.set_stylebox(&"grabber_highlight", &"VScrollBar", _bar(DeskPaint.INK))
	theme.set_stylebox(&"grabber_pressed", &"VScrollBar", _bar(DeskPaint.INK))


static func _box(fill: Color, edge: Color, side: int, top: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(3)
	box.content_margin_left = side
	box.content_margin_right = side
	box.content_margin_top = top
	box.content_margin_bottom = top
	return box


static func _tab(fill: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = _box(fill, fill.darkened(0.25), 20, 9)
	box.set_corner_radius_all(0)
	box.border_width_bottom = 0
	return box


static func _bar(fill: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(2)
	box.content_margin_left = 3
	box.content_margin_right = 3
	return box
