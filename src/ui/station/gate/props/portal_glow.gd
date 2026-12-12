class_name PortalGlow
extends Control
## The open wormhole's light on the portal console: a cold blue wash added over the panel, brightest
## on the desk top at the middle (under the Ring), falling off to the sides and down the face,
## with a bright edge along the desk's front lip; it shimmers with the horizon. Drawn additively
## over the console and its bays; dark while no wormhole is open (light 0).
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The horizon's blue.
const BLUE: Color = Color(0.32, 0.58, 1.0)
## Columns and rows of the wash's grid.
const COLUMNS: int = 24
const ROWS: int = 8

## How fast the wash comes up or fades, per second.
const FADE: float = 1.5

## How bright the wash is now: 0 (no wormhole) to 1; it eases toward [member target].
var light: float = 0.0
## The brightness to ease to: 1 while a wormhole is open, else 0.
var target: float = 0.0
## The desk top's y (brightest) and how far down the wash reaches.
var top: float = 0.0
var reach: float = 300.0

var _time: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = additive


func _process(delta: float) -> void:
	_time += delta
	var was: float = light
	light = move_toward(light, target, FADE * delta)
	if light > 0.0 or was > 0.0:
		queue_redraw()


## The wash's strength at [param at] (0 to 1), before the shimmer.
func strength_at(at: Vector2) -> float:
	var across: float = (at.x - size.x * 0.5) / (size.x * 0.5)
	var down: float = clampf((at.y - top) / reach, 0.0, 1.0)
	return exp(-across * across) * pow(1.0 - down, 1.3)


func _draw() -> void:
	if light <= 0.0:
		return
	var shimmer: float = 0.88 + 0.08 * sin(_time * 2.3) + 0.04 * sin(_time * 7.1)
	var k: float = light * shimmer
	var w: float = size.x / COLUMNS
	var h: float = reach / ROWS
	for row: int in ROWS:
		for col: int in COLUMNS:
			var a: Vector2 = Vector2(col * w, top + row * h)
			var quad: PackedVector2Array = [
				a, a + Vector2(w, 0), a + Vector2(w, h), a + Vector2(0, h)
			]
			var colours: PackedColorArray = []
			for corner: Vector2 in quad:
				colours.append(Color(BLUE, 0.5 * k * strength_at(corner)))
			draw_polygon(quad, colours)
	var edge: PackedVector2Array = []
	var edge_colours: PackedColorArray = []
	for col: int in COLUMNS + 1:
		var x: float = col * w
		edge.append(Vector2(x, top + 1.0))
		edge_colours.append(Color(BLUE.lightened(0.4), k * strength_at(Vector2(x, top))))
	draw_polyline_colors(edge, edge_colours, 3.0, true)
