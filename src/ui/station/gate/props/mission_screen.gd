class_name MissionScreen
extends ConsoleScreen
## The screen of the mission bay: a tick or a cross, whether a team can go, and why not.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

const SIZE: Vector2 = Vector2(1064, 400)

var _bay: MissionBay = null


## Shows [param bay].
func _init(bay: MissionBay) -> void:
	_bay = bay
	size = SIZE


func _paint() -> void:
	var alone: bool = _bay.reason.is_empty()
	var row: float = size.y * 0.5 if alone else 138.0
	var mark: Vector2 = Vector2(INSET + 50.0, row)
	draw_arc(mark, 46.0, 0.0, TAU, 48, PHOSPHOR, 7.0, true)
	var strokes: Array[PackedVector2Array] = [
		[Vector2(-20, -20), Vector2(20, 20)], [Vector2(20, -20), Vector2(-20, 20)]
	]
	if _bay.status_ok:
		strokes = [[Vector2(-24, 0), Vector2(-7, 20), Vector2(26, -20)]]
	for stroke: PackedVector2Array in strokes:
		draw_polyline(Transform2D(0.0, mark) * stroke, PHOSPHOR, 10.0, true)
	var left: float = mark.x + 76.0
	_write(Vector2(left, row + 3.0), _bay.status_line, 92, PHOSPHOR)
	if alone:
		return
	var style: RefText = RefText.make(RefText.MONO_BOLD, 50, Color(PHOSPHOR, 0.85))
	var rows: PackedStringArray = RefFit.wrapped(style, _bay.reason, size.x - INSET * 2.0, 2)
	for k: int in rows.size():
		style.draw(self, Vector2(INSET, 246.0 + 62.0 * k), rows[k], "lm")
