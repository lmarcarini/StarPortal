class_name OfficeTab
extends Button
## One divider at the window's right edge ([OfficeTabs]): manila with a symbol, standing further
## out while its section is open; its name shows beside it only while it is pointed at or has focus.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## How far a tab that is not open stands back from the folder.
const BACK: float = 44.0
const _SHUT: Color = Color8(172, 146, 100)
const _RED: Color = Color8(158, 34, 26)

var icon_id: StringName = &""
var name_key: StringName = &""
## Whether its section lies open.
var is_open: bool = false:
	set(value):
		is_open = value
		queue_redraw()
## How much waits in the section (0: no count).
var count: int = 0:
	set(value):
		if count != value:
			count = value
			queue_redraw()


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())


func _ready() -> void:
	accessibility_name = tr(name_key)


func _draw() -> void:
	var pointed: bool = is_hovered() or has_focus(true)
	z_index = 50 if pointed else 0
	var left: float = 0.0 if is_open else BACK - (8.0 if pointed else 0.0)
	var face: Rect2 = Rect2(left, 0, size.x - left + 12.0, size.y)
	var fill: Color = DeskPaint.MANILA if is_open else _SHUT.lightened(0.1 if pointed else 0.0)
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.corner_radius_top_left = 0 if is_open else 12
	box.corner_radius_bottom_left = box.corner_radius_top_left
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 7
	draw_style_box(box, face)
	DeskPaint.tiled(
		self, face.grow_individual(-12, -2, 0, -2), DeskPaint.PAPER, Color(1, 1, 1, 0.16)
	)
	var middle: Vector2 = Vector2(BACK + 18.0 + (size.x - BACK) * 0.22, size.y * 0.5)
	RefIcons.draw(self, icon_id, Rect2(middle - Vector2(19, 19), Vector2(38, 38)), DeskPaint.INK)
	if count > 0:
		_draw_count(middle + Vector2(29, -20))
	if has_focus(true):
		RefPaint.outline(
			self, Rect2(left, 0, size.x - left, size.y).grow(-3.0), RefPaint.AMBER_HI, 2.0
		)
	if pointed:
		_draw_name(left)


func _draw_count(at: Vector2) -> void:
	draw_circle(at, 14.0, _RED, true, -1.0, true)
	var style: RefText = RefText.make(RefText.LABEL, 18, DeskPaint.SHEET)
	style.draw(self, at + Vector2(0, 1), str(count) if count < 100 else "99", "mm")


func _draw_name(left: float) -> void:
	var words: String = tr(name_key)
	var style: RefText = RefText.make(RefText.LABEL, 22, RefPaint.AMBER_HI, 1.0)
	var plate := Vector2(style.width(words) + 24.0, 34.0)
	var rect: Rect2 = Rect2(Vector2(left - plate.x - 8.0, (size.y - plate.y) * 0.5), plate)
	RingPaint.plate(self, rect)
	style.draw(self, rect.get_center(), words, "mm")
