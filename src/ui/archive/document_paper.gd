class_name DocumentPaper
extends Control
## The manila folder the Documents view lies in, with its one divider
## tab. Draws only; never takes the mouse.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

const _TAB: Vector2 = Vector2(168, 44)


func _init() -> void:
	name = &"DocumentPaper"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


func _draw() -> void:
	var tab := Rect2(Vector2(DeskLayout.TABS_X - DeskLayout.FOLDER_INSET.x, -_TAB.y), _TAB)
	DeskPaint.sheet(self, tab, DeskPaint.MANILA)
	RefText.make(RefText.LABEL, 18, DeskPaint.INK, 2.0).draw(
		self, tab.get_center(), tr(&"DESK_DRAWER_DOCUMENTS"), "mm"
	)
	DeskPaint.sheet(self, Rect2(Vector2.ZERO, size), DeskPaint.MANILA)
