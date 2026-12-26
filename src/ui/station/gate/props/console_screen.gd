@abstract class_name ConsoleScreen
extends Control
## A picture on one of the portal console's tubes: green phosphor on dark glass with scanlines. It
## is drawn into a viewport of its own that PortalConsole3D shows on the tube, at about three and a
## half times its size on a 1080p view, so its text is large on purpose. The tube's frame covers a
## little of each edge and rounds the corners: keep INSET clear. Subclasses paint it (_paint).
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The phosphor, and the amber of a warning.
const PHOSPHOR: Color = Color8(127, 214, 138)
const AMBER: Color = Color(1.0, 0.68, 0.2)
const GLASS: Color = Color8(5, 13, 8)
## Kept clear at the edges.
const INSET: float = 52.0

var _time: float = 0.0

## Paints the picture over the dark glass.
@abstract func _paint() -> void


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), GLASS)
	_paint()
	var y: float = 0.0
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(0, 0, 0, 0.22), 3.0)
		y += 9.0


## Writes [param text] at [param at] (its left, middle), shrunk to end before the edge.
func _write(at: Vector2, text: String, px: int, ink: Color) -> void:
	var style: RefText = RefText.make(RefText.MONO_BOLD, px, ink)
	var room: float = size.x - at.x - INSET
	RefFit.shrunk(style, text, room, 30).draw(self, at, text, "lm")
