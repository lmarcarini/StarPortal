class_name DeskSurface
extends Control
## What lies behind an open folder in the Office: the 3D desk out of focus and dimmed, so opening a
## section never leaves the room. Without a desk to show (a folder on its own) it is plain dark
## wood. Draws only; never takes the mouse.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Wood tint, and the dark laid over the desk so the paper stands out.
const WOOD_TINT: Color = Color(1.1, 1.0, 1.0)
const DIM: Color = Color(0.02, 0.015, 0.01, 0.42)

## The Office's desk, shared by every folder.
var desk: OfficeDesk = null:
	set(value):
		desk = value
		_wake()


func _init() -> void:
	name = &"DeskSurface"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(_wake)


## Draws the desk behind afresh, on the emergency light in a blackout.
func show_state(state: GameState) -> void:
	if desk != null and is_visible_in_tree():
		desk.set_blackout(PowerAlarm.is_blackout(state))


func _wake() -> void:
	if desk != null and is_visible_in_tree():
		desk.lay_sheets()
		desk.stage.wake()
	queue_redraw()


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	if desk == null:
		DeskPaint.tiled(self, rect, DeskPaint.WOOD, WOOD_TINT)
		return
	draw_texture_rect(desk.stage.get_soft(), rect, false)
	draw_rect(rect, DIM)
