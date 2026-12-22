class_name DocumentPaper
extends Control
## The manila folder the Documents view lies in, with its one divider
## tab. Draws only; never takes the mouse.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)


func _init() -> void:
	name = &"DocumentPaper"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


func _draw() -> void:
	TwoSheetFolder.draw_tab(self, &"DESK_DRAWER_DOCUMENTS")
	DeskPaint.sheet(self, Rect2(Vector2.ZERO, size), DeskPaint.MANILA)
