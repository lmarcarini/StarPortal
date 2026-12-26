class_name BaseShade
extends Control
## The soft dark at the top and the bottom of the full-screen base, under the readings, the tray
## and the Ring, so that words read there with no plate behind them. Never takes the mouse.
## Bible: docs/content/interface-reference.md section 11 (the Ring overlay)

const TOP: float = 120.0
const BOTTOM: float = 330.0


func _init() -> void:
	name = &"BaseShade"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _draw() -> void:
	RingPaint.fade(self, Rect2(0, 0, size.x, TOP), 0.8, 0.0)
	RingPaint.fade(self, Rect2(0, size.y - BOTTOM, size.x, BOTTOM), 0.0, 0.88)
