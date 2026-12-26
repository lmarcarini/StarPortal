class_name CommsScreen
extends ConsoleScreen
## The scope of the communications bay: the channel's name over a live trace while someone can
## answer, or a flat line and "no signal".
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

const SIZE: Vector2 = Vector2(624, 400)

var _bay: CommsBay = null


## Shows [param bay].
func _init(bay: CommsBay) -> void:
	_bay = bay
	size = SIZE


func _paint() -> void:
	var lit: bool = _bay.can_act()
	for x: float in range(int(INSET), int(size.x - INSET), 65):
		draw_line(Vector2(x, 40), Vector2(x, size.y - 40), Color(PHOSPHOR, 0.08), 3.0)
	var key: String = "PORTAL_CHANNEL_TEAM" if _bay.team_channel else "PORTAL_CHANNEL_WORLD"
	var words: String = tr(key if lit else "PORTAL_CHANNEL_NONE")
	_write(Vector2(INSET, 78), words, 62, Color(PHOSPHOR, 1.0 if lit else 0.6))
	var trace: PackedVector2Array = []
	for i: int in 90:
		var u: float = float(i) / 89.0
		var wave: float = sin(u * 26.0 + _time * 6.0) * sin(u * 3.0 + _time) * 88.0
		trace.append(Vector2(lerpf(30.0, size.x - 30.0, u), 238.0 + (wave if lit else 0.0)))
	draw_polyline(trace, Color(PHOSPHOR, 0.22), 20.0, true)
	draw_polyline(trace, Color(PHOSPHOR, 1.0 if lit else 0.6), 7.0, true)
