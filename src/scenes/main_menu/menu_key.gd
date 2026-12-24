class_name MenuKey
extends Button
## A line of the main menu: large letters straight on the picture, amber with a bar at their left
## while chosen (focused or under the pointer, which takes the focus). May carry a smaller line
## of detail under it. Letters have a dark edge, so they read over any picture.
## Bible: docs/bible/art-and-audio.md#ui-and-typography

## Letter sizes of the key and of its detail, before the interface scale.
const SIZE: int = 58
const DETAIL_SIZE: int = 32
## Space at the left for the bar, and the bar's width.
const INDENT: float = 32.0
const BAR: float = 6.0

## The line under the key; "" for none.
var detail: String = "":
	set(value):
		detail = value
		_fit()

var _key: StringName = &""
var _scale: float = 1.0
var _detail_style: RefText = null


func _init(key: StringName = &"") -> void:
	_key = key
	name = String(key).to_pascal_case()
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_theme_color_override(&"font_color", UiPalette.TEXT)
	add_theme_color_override(&"font_outline_color", MenuBackdrop.SHADE)
	for state: StringName in [&"font_focus_color", &"font_hover_color", &"font_pressed_color"]:
		add_theme_color_override(state, UiPalette.SELECT)
	add_theme_color_override(&"font_hover_pressed_color", UiPalette.SELECT)
	mouse_entered.connect(grab_focus)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	set_interface_scale(1.0)


## Sizes the letters for interface scale [param scale_to].
func set_interface_scale(scale_to: float) -> void:
	_scale = scale_to
	add_theme_font_override(&"font", RefText.make(RefText.LABEL, 0, Color.WHITE, 3.0).get_font())
	add_theme_font_size_override(&"font_size", roundi(SIZE * _scale))
	add_theme_constant_override(&"outline_size", roundi(6 * _scale))
	_detail_style = RefText.make(
		RefText.LABEL_MEDIUM, roundi(DETAIL_SIZE * _scale), UiPalette.TEXT, 1.0
	)
	_fit()


func _fit() -> void:
	var box := StyleBoxEmpty.new()
	box.content_margin_left = INDENT * _scale
	if not detail.is_empty():
		box.content_margin_bottom = DETAIL_SIZE * 1.35 * _scale
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		add_theme_stylebox_override(state, box)
	add_theme_stylebox_override(&"hover_pressed", box)
	queue_redraw()


func _draw() -> void:
	if has_focus():
		draw_rect(Rect2(0, 6, BAR * _scale, size.y - 12), UiPalette.SELECT)
	if not detail.is_empty():
		var at := Vector2(INDENT * _scale + 2, size.y - DETAIL_SIZE * 0.75 * _scale)
		_detail_style.draw(self, at, detail, "lm")


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED or what == NOTIFICATION_ENTER_TREE:
		text = tr(_key).to_upper()
