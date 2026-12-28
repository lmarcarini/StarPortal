class_name IndexTab
extends Button
## A tab of the Locations drawer (M18-07): a manila divider tab with its name and count (raised
## when active), a biome chip (paper when on, steel when off) or a word of the sort switch (dark
## when chosen). Draws itself.
## Bible: docs/content/m18-simple-record.md section 7

## How the tab looks.
enum Look { DIVIDER, CHIP, SORT }

## The look.
var look: Look = Look.DIVIDER
## The name (a translation key or text).
var caption: String = ""
## The count drawn at the right of a divider; -1 for none.
var count: int = -1
## True while the tab is the active one (or the chip is on).
var active: bool = false:
	set(value):
		active = value
		queue_redraw()


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	RefKeyLook.clear_boxes(self)
	for event: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		event.connect(queue_redraw)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var words: String = tr(caption).to_upper()
	match look:
		Look.DIVIDER:
			var top: float = 0.0 if active else 10.0
			var tab := Rect2(Vector2(0, top), Vector2(size.x, size.y - top))
			DeskPaint.shadow(self, tab)
			DeskPaint.sheet(self, tab, DeskPaint.MANILA.lightened(0.08 if active else 0.0))
			var mid := Vector2(14, tab.get_center().y)
			var number: String = str(count) if count >= 0 else ""
			var figures: RefText = RefText.make(RefText.MONO_BOLD, 17, DeskPaint.INK)
			figures.draw(self, Vector2(size.x - 14, mid.y), number, "rm")
			var room: float = size.x - 36.0 - figures.width(number)
			RefFit.draw_name(
				self, mid, RefText.make(RefText.LABEL, 17, DeskPaint.INK, 2.0), words, room
			)
		Look.CHIP:
			var fill: Color = DeskPaint.SHEET if active else Color8(58, 60, 54)
			draw_rect(rect, fill)
			draw_rect(rect, Color8(20, 20, 18), false, 1.0)
			var ink: Color = DeskPaint.INK if active else DeskPaint.SHEET.darkened(0.15)
			_draw_centred(RefText.make(RefText.LABEL, 14, ink, 1.0), words)
		Look.SORT:
			if active:
				draw_rect(rect, Color8(30, 28, 24))
			var ink: Color = DeskPaint.SHEET if active else DeskPaint.INK
			_draw_centred(RefText.make(RefText.LABEL, 15, ink, 1.0), words)
	if has_focus(true) or (is_hovered() and not active):
		RefPaint.outline(self, rect.grow(2.0), RefPaint.AMBER_HI, 2.0)


## Draws [param words] in the middle, a little smaller when the tab is too narrow for them.
func _draw_centred(style: RefText, words: String) -> void:
	RefFit.shrunk(style, words, size.x - 12.0, 11).draw(self, size * 0.5, words, "mm")
