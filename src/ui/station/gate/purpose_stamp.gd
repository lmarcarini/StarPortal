class_name PurposeStamp
extends Control
## A purpose's rubber stamp as a control (M9-07): the mission sheet's stamp (MissionSheetPaint)
## for places that lay out with containers, such as the team report. Shows [member purpose] and,
## when set, [member days].
## Bible: docs/content/m9-expeditions-first.md section 5

## The purpose shown (ExpeditionState.Purpose).
var purpose: int = ExpeditionState.Purpose.NONE:
	set(value):
		purpose = value
		queue_redraw()
## The days shown at the right ("" for none).
var days: String = "":
	set(value):
		days = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(240, 46)


func _draw() -> void:
	var words: PackedStringArray = [tr(PurposeLook.stamp_key(purpose)), days]
	MissionSheetPaint.stamp(self, Rect2(Vector2(4, 2), size - Vector2(8, 4)), purpose, words)
