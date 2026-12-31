class_name DebriefFindRow
extends Button
## One thing a team brought home, on the team report (owner, 2026-12-24): its icon, what it is,
## and under it where it is now. Pressing it goes there (DebriefSheet.find_requested).
## Presentation only.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)

## Side of the icon.
const ICON_SIDE: float = 30.0
const TITLE_SIZE: int = 20
const PLACE_SIZE: int = 16

## The find shown (TripFinds).
var find: Dictionary = {}

## True when the row is only as wide as its name.
var _is_short: bool = false
var _row: HBoxContainer = HBoxContainer.new()
var _words: VBoxContainer = VBoxContainer.new()


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style(&"normal", UiPalette.PANEL, Color.TRANSPARENT)
	for state: StringName in [&"hover", &"focus", &"pressed", &"hover_pressed"]:
		_style(state, UiPalette.PANEL.lightened(0.08), UiPalette.SELECT)
	_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override(&"separation", 12)
	add_child(_row)
	_row.minimum_size_changed.connect(_fit)


## Shows [param shown] of the trip to [param world_id], read from [param state].
func show_find(shown: Dictionary, world_id: StringName, state: GameState) -> void:
	_add_icon(shown)
	_add_line("Title", DebriefFinds.title(shown, world_id, state), TITLE_SIZE, UiPalette.TEXT)
	_add_line("Place", DebriefFinds.place(shown, world_id, state), PLACE_SIZE, UiPalette.TEXT_DIM)
	_fit()


## Shows only the name of [param shown], as wide as it is (the report's short screen); where it is
## stands in the tooltip.
func show_name(shown: Dictionary, world_id: StringName, state: GameState) -> void:
	_is_short = true
	_add_icon(shown)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tooltip_text = DebriefFinds.place(shown, world_id, state)
	_add_line("Title", DebriefFinds.short_title(shown, world_id, state), TITLE_SIZE, UiPalette.TEXT)
	(_words.get_node(^"Title") as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	_fit()


## The text of the line named [param line] ("Title" or "Place").
func get_line(line: String) -> String:
	return (_words.get_node(line) as Label).text


func _add_icon(shown: Dictionary) -> void:
	find = shown
	name = "Find_%s" % shown["kind"]
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(ICON_SIDE, ICON_SIDE)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(
		func() -> void:
			var area := Rect2(Vector2.ZERO, icon.size)
			RefIcons.draw(icon, DebriefFinds.icon(find), area, UiPalette.SELECT)
	)
	_row.add_child(icon)
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_theme_constant_override(&"separation", 0)
	_row.add_child(_words)


func _add_line(line: String, text: String, px: int, ink: Color) -> void:
	var label := Label.new()
	label.name = line
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	label.add_theme_font_override(&"font", RefText.LABEL if px >= 20 else RefText.LABEL_MEDIUM)
	label.add_theme_font_size_override(&"font_size", px)
	label.add_theme_color_override(&"font_color", ink)
	_words.add_child(label)


## A Button does not grow with its children: keeps it as tall as its words, and as wide when short.
func _fit() -> void:
	var words: Vector2 = _row.get_combined_minimum_size()
	custom_minimum_size.y = words.y + 16.0
	if _is_short:
		custom_minimum_size.x = words.x + 16.0


func _style(state: StringName, ground: Color, edge: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = ground
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	add_theme_stylebox_override(state, box)
