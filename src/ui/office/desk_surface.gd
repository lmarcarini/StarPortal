class_name DeskSurface
extends Control
## The Office desk top (owner, 2026-12-16): the wood over the whole window, under one lamp: warm
## in the middle, dark towards the corners. In a blackout the room is on emergency light: the
## desk sinks into the dark under a red tint. Draws only; never takes the mouse.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Wood tint, full light (above 1: the texture is dark walnut, lifted to a warm oak).
const WOOD_TINT: Color = Color(1.9, 1.9, 2.1)
## Washes in a blackout: the dark, then the red of the emergency lamps.
const DARK: Color = Color(0, 0, 0, 0.42)
const EMERGENCY: Color = Color(0.55, 0.04, 0.0, 0.16)

## The lamp's light at the middle of the desk, and the dark in its corners.
const LAMP: Color = Color(1.0, 0.86, 0.6, 0.07)
const CORNER: Color = Color(0.03, 0.015, 0.0, 0.72)

## Whether the request rail hangs across the desk (not while a folder lies on it).
var has_rail: bool = true:
	set(value):
		if value != has_rail:
			has_rail = value
			queue_redraw()

var _blackout: bool = false
var _light: GradientTexture2D = _make_light()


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
	var desk: Rect2 = Rect2(Vector2.ZERO, size)
	DeskPaint.tiled(self, desk, DeskPaint.WOOD, WOOD_TINT)
	draw_texture_rect(_light, desk, false)
	if has_rail:
		_draw_rail()
	if _blackout:
		draw_rect(desk, DARK)
		draw_rect(desk, EMERGENCY)


## The lamp's pool of light and the dark round it, stretched over the desk.
static func _make_light() -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.offsets = [0.0, 0.45, 1.0]
	ramp.colors = [LAMP, Color(CORNER, 0.04), CORNER]
	var light := GradientTexture2D.new()
	light.gradient = ramp
	light.width = 256
	light.height = 256
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.45)
	light.fill_to = Vector2(1.05, 1.05)
	return light


## The request rail: a steel rod across the top of the desk.
func _draw_rail() -> void:
	var rail: Rect2 = DeskLayout.region(&"rail", size.x)
	rail.position -= position
	var rod: Rect2 = Rect2(rail.position + Vector2(0, 4), Vector2(rail.size.x, 12))
	draw_rect(rod.grow(2.0), Color(0, 0, 0, 0.35))
	RefPaint.gradient(self, rod, 6.0, [Color8(170, 172, 164), Color8(92, 94, 88)])
