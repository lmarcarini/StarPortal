class_name DeskSurface
extends Control
## The Office desk top (owner, 2026-12-16): the wood, darker towards the edges, framed by the
## station area. In a blackout the room is on emergency light: the desk sinks into the dark
## under a red tint. Draws only; never takes the mouse.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Wood tint, full light (above 1: the texture is dark walnut, lifted to a warm oak).
const WOOD_TINT: Color = Color(1.9, 1.9, 2.1)
## Washes in a blackout: the dark, then the red of the emergency lamps.
const DARK: Color = Color(0, 0, 0, 0.42)
const EMERGENCY: Color = Color(0.55, 0.04, 0.0, 0.16)

var _blackout: bool = false


func _init() -> void:
	name = &"DeskSurface"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows the emergency light while [param on].
func set_blackout(on: bool) -> void:
	if on != _blackout:
		_blackout = on
		queue_redraw()


## Whether the emergency light is on.
func is_blackout() -> bool:
	return _blackout


func _draw() -> void:
	var desk: Rect2 = DeskLayout.region(&"desk", size.x)
	desk.position -= position
	draw_rect(desk.grow(6.0), Color8(20, 14, 9))
	DeskPaint.tiled(self, desk, DeskPaint.WOOD, WOOD_TINT)
	for i: int in 6:
		var edge: float = 22.0 + i * 16.0
		var band: Rect2 = desk.grow(-edge)
		draw_rect(band, Color(0, 0, 0, 0.035), false, 16.0)
	_draw_rail()
	if _blackout:
		draw_rect(desk, DARK)
		draw_rect(desk, EMERGENCY)


## The request rail: a steel rod across the top of the desk.
func _draw_rail() -> void:
	var rail: Rect2 = DeskLayout.region(&"rail", size.x)
	rail.position -= position
	var rod: Rect2 = Rect2(rail.position + Vector2(0, 4), Vector2(rail.size.x, 12))
	draw_rect(rod.grow(2.0), Color(0, 0, 0, 0.35))
	RefPaint.gradient(self, rod, 6.0, [Color8(170, 172, 164), Color8(92, 94, 88)])
