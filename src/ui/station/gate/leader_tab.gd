class_name LeaderTab
extends Control
## The leader's brass chevron tab as a control (M9-07), set under a face (team report).
## Bible: docs/content/m9-expeditions-first.md section 5


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	MissionSheetPaint.leader_tab(self, Rect2(Vector2.ZERO, size))
