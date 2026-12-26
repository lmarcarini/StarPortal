class_name DroneScopeScreen
extends ConsoleScreen
## The scope of the Drone's controls: how the Drone is, and the Drone from above while it rests on
## its station, or a sweeping radar while it is out. A warning is amber.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

const SIZE: Vector2 = Vector2(1064, 400)
const _MIDDLE: Vector2 = Vector2(850, 200)

var _bay: DroneControlBay = null


## Shows [param bay].
func _init(bay: DroneControlBay) -> void:
	_bay = bay
	size = SIZE


func _paint() -> void:
	for ring: float in [75.0, 150.0]:
		draw_arc(_MIDDLE, ring, 0.0, TAU, 64, Color(PHOSPHOR, 0.16), 4.0, true)
	draw_line(_MIDDLE - Vector2(165, 0), _MIDDLE + Vector2(165, 0), Color(PHOSPHOR, 0.12), 4.0)
	draw_line(_MIDDLE - Vector2(0, 165), _MIDDLE + Vector2(0, 165), Color(PHOSPHOR, 0.12), 4.0)
	if _bay.out:
		var sweep: Vector2 = Vector2.from_angle(_time * 2.4) * 150.0
		draw_line(_MIDDLE, _MIDDLE + sweep, Color(PHOSPHOR, 0.7), 7.0, true)
		draw_circle(_MIDDLE + Vector2(62, -82), 11.0, PHOSPHOR)
	elif _bay.docked:
		_paint_drone()
	var ink: Color = AMBER if _bay.is_warning() else PHOSPHOR
	var style: RefText = RefText.make(RefText.MONO_BOLD, 88, ink)
	var words: String = tr(_bay.status_key())
	var room: float = _MIDDLE.x - 175.0 - INSET
	if style.width(words) > room:
		style = RefText.make(RefText.MONO_BOLD, 70, ink)
	var rows: PackedStringArray = RefFit.wrapped(style, words, room, 3)
	for k: int in rows.size():
		var y: float = size.y * 0.5 + (k - (rows.size() - 1) * 0.5) * 84.0
		style.draw(self, Vector2(INSET, y), rows[k], "lm")


## The Drone from above: its hull, four arms and their rotors.
func _paint_drone() -> void:
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var tip: Vector2 = _MIDDLE + corner * Vector2(90, 70)
		draw_line(_MIDDLE, tip, PHOSPHOR, 8.0, true)
		draw_arc(tip, 36.0, 0.0, TAU, 32, PHOSPHOR, 6.0, true)
		var blade: Vector2 = Vector2.from_angle(_time * 2.5 * corner.x * corner.y) * 29.0
		draw_line(tip - blade, tip + blade, Color(PHOSPHOR, 0.6), 6.0, true)
	var hull: Rect2 = Rect2(_MIDDLE - Vector2(58, 28), Vector2(116, 56))
	draw_colored_polygon(RefPaint.rounded(hull, 25.0), PHOSPHOR)
