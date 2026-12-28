class_name OrdersSheet
extends Control
## The opening orders pinned over the desk's cork board (owner, 2026-12-16): one wide paper, GET
## THE RING RUNNING, with a tick box per line of the [OpeningChecklist] that ticks itself as it
## holds. It hangs there while the checklist is open. A picture laid on the 3D desk.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Size it is laid out at.
const SIZE: Vector2 = Vector2(458, 150)

var _done: Array[bool] = []


## Reads the checklist of [param state].
func show_state(state: GameState) -> void:
	_done.clear()
	for line: StringName in OpeningChecklist.LINES:
		_done.append(OpeningChecklist.is_done(state, line))
	queue_redraw()


## Which lines are ticked, in order.
func get_ticks() -> Array[bool]:
	return _done.duplicate()


func _draw() -> void:
	DeskPaint.sheet(self, Rect2(Vector2.ZERO, size))
	var head: RefText = RefText.make(RefText.LABEL, 24, DeskPaint.INK_RED, 2.0)
	var words: String = tr(&"DESK_ORDERS_TITLE")
	var room: float = size.x - 80.0
	RefFit.shrunk(head, words, room, 16).draw(self, Vector2(size.x * 0.5, 24), words, "mm")
	draw_line(Vector2(18, 42), Vector2(size.x - 18, 42), DeskPaint.INK, 2.0)
	for i: int in _done.size():
		_draw_line(i, 62.0 + i * 32.0)


func _draw_line(i: int, y: float) -> void:
	var box: Rect2 = Rect2(20, y - 11, 22, 22)
	draw_rect(box, DeskPaint.INK, false, 2.0)
	if _done[i]:
		var tick: PackedVector2Array = [
			box.position + Vector2(4, 11),
			box.position + Vector2(9, 18),
			box.position + Vector2(21, 1)
		]
		draw_polyline(tick, DeskPaint.INK_RED, 3.0)
	var line: String = tr("CHECKLIST_" + String(OpeningChecklist.LINES[i]).to_upper())
	var ink: Color = DeskPaint.INK_DIM if _done[i] else DeskPaint.INK
	var style: RefText = RefText.make(RefText.LABEL_MEDIUM, 23, ink)
	RefFit.shrunk(style, line, size.x - 76.0, 15).draw(self, Vector2(56, y), line, "lm")
