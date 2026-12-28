class_name CabinetDrawer
extends Button
## One drawer of the Office's filing cabinet (owner, 2026-12-16): a steel face with a paper
## label card and a pull. Unread papers stick up out of the drawer, one sheet each (at most
## [constant MAX_SHEETS]), with no count. A click opens the drawer's folder over the desk.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Sheets drawn at most.
const MAX_SHEETS: int = 3
## Drawer face tint.
const FACE: Color = Color8(118, 126, 108)

## The label's translation key.
var label_key: StringName = &""
## Papers sticking out (unread).
var sheets: int = 0:
	set(value):
		sheets = value
		queue_redraw()


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())


func _draw() -> void:
	_draw_sheets()
	var face: Rect2 = Rect2(Vector2(0, 0), size)
	draw_rect(face.grow(2.0), Color8(16, 17, 15))
	DeskPaint.tiled(self, face, DeskPaint.DRAWER, FACE.lightened(0.08 if is_hovered() else 0.0))
	draw_rect(face, Color(1, 1, 1, 0.08), false, 2.0)
	var card: Rect2 = Rect2(size.x * 0.5 - 92, 18, 184, 44)
	DeskPaint.sheet(self, card)
	var style: RefText = RefText.make(RefText.LABEL, 26, DeskPaint.INK, 3.0)
	RefFit.shrunk(style, tr(label_key), card.size.x - 24.0, 16).draw(
		self, card.get_center() + Vector2(0, 2), tr(label_key), "mm"
	)
	var pull: Rect2 = Rect2(size.x * 0.5 - 70, size.y - 34, 140, 18)
	draw_rect(pull, Color8(14, 15, 13))
	draw_rect(pull.grow(-3.0), Color8(46, 48, 44))
	if has_focus(true):
		RefPaint.outline(self, face.grow(3.0), RefPaint.AMBER_HI, 2.0)


## Papers poking out above the drawer face, each a little offset.
func _draw_sheets() -> void:
	for i: int in mini(sheets, MAX_SHEETS):
		var offset: float = i * 26.0
		var sheet: Rect2 = Rect2(40 + offset, -22 + i * 4, size.x - 120 - offset * 0.5, 30)
		DeskPaint.sheet(self, sheet)
		for line: int in 2:
			var y: float = sheet.position.y + 9 + line * 8
			draw_line(
				Vector2(sheet.position.x + 12, y),
				Vector2(sheet.end.x - 30 - line * 40, y),
				DeskPaint.INK_DIM,
				1.0
			)
