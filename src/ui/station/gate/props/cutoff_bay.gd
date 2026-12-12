class_name CutoffBay
extends ConsoleBay
## The portal control bay of the portal console (replaces CLOSE): a recess framed in hazard
## stripes holding a big red cut-off button under a clear hinged guard, stencilled HORIZON
## CUT-OFF, with a red lamp. Armed (the Drone is out and the first click lifted the guard), the
## guard stands open and the lamp blinks; the next click shuts the wormhole.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The bay's size.
const BAY_SIZE: Vector2 = Vector2(280, 200)

const _WELL: Rect2 = Rect2(40, 18, 200, 138)

## True while the guard is up, waiting for the press.
var armed: bool = false


func _ready() -> void:
	size = BAY_SIZE
	custom_minimum_size = BAY_SIZE


func bay_name() -> String:
	return "PORTAL_BAY_CUTOFF"


func _paint_bay() -> void:
	PanelPaint.face(self, Rect2(Vector2.ZERO, size))
	PanelPaint.screws(self, Rect2(Vector2.ZERO, size))
	_hazard_frame(_WELL.grow(10.0))
	PanelPaint.recess(self, _WELL)
	var centre: Vector2 = _WELL.get_center() + Vector2(0, 4)
	draw_circle(centre + Vector2(0, 6), 50.0, Color(0, 0, 0, 0.6))
	draw_circle(centre, 50.0, Color8(60, 14, 10))
	draw_circle(centre, 44.0, Color8(150, 30, 20))
	draw_circle(centre + Vector2(-6, -8), 30.0, Color8(196, 52, 36))
	draw_circle(centre + Vector2(-14, -18), 9.0, Color(1, 1, 1, 0.25))
	_paint_guard(centre)
	var on: bool = can_act() and (not armed or fmod(get_time() * 2.0, 1.0) < 0.6)
	PanelPaint.led(self, Vector2(26, 30), RefPaint.RED, on)
	draw_string(
		RefText.LABEL,
		Vector2(0, 188),
		"HORIZON CUT-OFF",
		HORIZONTAL_ALIGNMENT_CENTER,
		size.x,
		18,
		Color(RefPaint.HAZARD_YELLOW, 0.85)
	)


func _paint_guard(centre: Vector2) -> void:
	if armed:
		var up: Rect2 = Rect2(_WELL.position.x + 10, _WELL.position.y - 4, _WELL.size.x - 20, 10)
		draw_rect(up, Color(0.8, 0.9, 1.0, 0.3))
		draw_rect(up, Color(0.85, 0.92, 1.0, 0.6), false, 1.5)
		return
	var guard: Rect2 = Rect2(centre - Vector2(62, 58), Vector2(124, 116))
	draw_rect(guard, Color(0.75, 0.85, 0.95, 0.12))
	draw_rect(guard, Color(0.85, 0.92, 1.0, 0.45), false, 2.0)
	draw_line(
		guard.position + Vector2(8, 10), guard.position + Vector2(40, 10), Color(1, 1, 1, 0.35), 3.0
	)
	draw_rect(
		Rect2(guard.position.x + 20, guard.position.y - 6, guard.size.x - 40, 6), Color8(90, 93, 96)
	)


func _hazard_frame(rect: Rect2) -> void:
	draw_rect(rect, Color8(30, 28, 22))
	var shape: PackedVector2Array = [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y)
	]
	var k: float = -rect.size.y
	while k < rect.size.x:
		var stripe: PackedVector2Array = [
			rect.position + Vector2(k, rect.size.y),
			rect.position + Vector2(k + 12, rect.size.y),
			rect.position + Vector2(k + 12 + rect.size.y, 0),
			rect.position + Vector2(k + rect.size.y, 0)
		]
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(stripe, shape):
			draw_colored_polygon(piece, RefPaint.HAZARD_YELLOW.darkened(0.2))
		k += 26.0
