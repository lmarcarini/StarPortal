class_name MissionBay
extends ConsoleBay
## The mission bay of the portal console (replaces TEAM): a wide phosphor screen of the
## expedition's status (READY when a team can be sent, else why not), the planned team and the
## destination, over a row of small keys. A click opens the full mission sheet.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The bay's size.
const BAY_SIZE: Vector2 = Vector2(520, 200)

const _SCREEN: Rect2 = Rect2(22, 22, 476, 128)

## The screen's big status line, and whether it is good news (a tick) or not (a cross).
var status_line: String = ""
var status_ok: bool = false
## The lines under it.
var detail_lines: Array[String] = []


func _ready() -> void:
	size = BAY_SIZE
	custom_minimum_size = BAY_SIZE


func bay_name() -> String:
	return "PORTAL_BAY_MISSION"


func _paint_bay() -> void:
	PanelPaint.face(self, Rect2(Vector2.ZERO, size))
	PanelPaint.screws(self, Rect2(Vector2.ZERO, size))
	PanelPaint.screen(self, _SCREEN, true)
	var green: Color = PanelPaint.PHOSPHOR
	var o: Vector2 = _SCREEN.position
	draw_string(
		RefText.MONO,
		o + Vector2(14, 22),
		"EXPEDITION STATUS",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		13,
		Color(green, 0.7)
	)
	var mark: Vector2 = o + Vector2(30, 56)
	draw_arc(mark, 14.0, 0.0, TAU, 24, green, 2.0, true)
	if status_ok:
		draw_polyline(
			[mark + Vector2(-7, 0), mark + Vector2(-2, 6), mark + Vector2(8, -6)], green, 3.0, true
		)
	else:
		draw_line(mark + Vector2(-6, -6), mark + Vector2(6, 6), green, 3.0, true)
		draw_line(mark + Vector2(6, -6), mark + Vector2(-6, 6), green, 3.0, true)
	draw_string(
		RefText.MONO_BOLD,
		o + Vector2(56, 66),
		status_line,
		HORIZONTAL_ALIGNMENT_LEFT,
		_SCREEN.size.x - 70,
		28,
		green
	)
	for i: int in detail_lines.size():
		draw_string(
			RefText.MONO,
			o + Vector2(14, 92 + i * 18),
			detail_lines[i],
			HORIZONTAL_ALIGNMENT_LEFT,
			_SCREEN.size.x - 28,
			14,
			Color(green, 0.85)
		)
	PanelPaint.scanlines(self, _SCREEN)
	for i: int in 8:
		var key: Rect2 = Rect2(24 + i * 40, 164, 30, 20)
		draw_rect(key.grow(1.5), PanelPaint.SEAM)
		RefPaint.gradient(self, key, 2.0, [Color8(74, 77, 80), Color8(44, 46, 48)])
	PanelPaint.led(self, Vector2(356, 174), RefPaint.AMBER, can_act())
	PanelPaint.stencil(self, Vector2(380, 180), "MISSION", 15)
