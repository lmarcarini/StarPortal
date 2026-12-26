class_name DialKey
extends BigKey
## The Gate's main key on the Ring overlay: a bronze plate standing on the Ring's top clamp, with
## its word and, under it, where it leads. Lit amber when it can dial or answer, red when it
## closes the wormhole, dark when it can do nothing.
## Bible: docs/content/interface-reference.md section 5 (ring_gate_dial)

## How far the post under the plate reaches, to the Ring's clamp.
const POST: float = 46.0
const _CORNER: float = 14.0
const _LEAST_CAPTION: int = 14

## Whether a press does something now (it is lit).
var is_ready: bool = true:
	set(value):
		if is_ready != value:
			is_ready = value
			queue_redraw()


func _draw() -> void:
	_draw_post()
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	var closes: bool = key_style == KeyStyle.HAZARD
	var ink: Color = Color8(38, 24, 6)
	if closes:
		_draw_face(rect, Color8(196, 46, 32), Color8(118, 22, 16), Color8(255, 118, 96))
		ink = Color8(255, 238, 226)
	elif is_ready:
		_draw_face(rect, Color8(255, 206, 118), Color8(206, 122, 26), RingPaint.BRONZE_HI)
	else:
		_draw_face(rect, RingPaint.FACE, RingPaint.FACE_LOW, RingPaint.BRONZE)
		ink = Color(RefPaint.TEXT, 0.6)
	if is_hovered():
		draw_polygon(RefPaint.rounded(rect.grow(-3.0), _CORNER - 2.0), [Color(1, 1, 1, 0.1)])
	var filled: float = (size.x - 12.0) * get_hold_progress()
	if filled > 0.0:
		draw_rect(Rect2(6, size.y - 9.0, filled, 5), Color8(255, 190, 90))
	_draw_text(ink)
	if has_focus(true):
		RefPaint.outline(self, rect.grow(4.0), RefPaint.AMBER_HI, 2.0)


func _draw_text(ink: Color) -> void:
	var middle: Vector2 = size * 0.5
	var word: RefText = RefText.make(RefText.LABEL, label_size, ink, 2.0)
	if caption.is_empty():
		word.draw(self, middle, tr(text), "mm")
		return
	word.draw(self, Vector2(middle.x, size.y * 0.36), tr(text), "mm")
	var room: float = size.x - 24.0
	var small: RefText = RefText.make(RefText.LABEL_MEDIUM, 18, ink)
	small = RefFit.shrunk(small, caption, room, _LEAST_CAPTION)
	small.draw(self, Vector2(middle.x, size.y * 0.77), RefFit.clipped(small, caption, room), "mm")


func _draw_face(rect: Rect2, top: Color, low: Color, edge: Color) -> void:
	var under: StyleBoxFlat = StyleBoxFlat.new()
	under.bg_color = edge
	under.set_corner_radius_all(int(_CORNER))
	under.shadow_color = Color(top, 0.32) if top != RingPaint.FACE else Color(0, 0, 0, 0.5)
	under.shadow_size = 14
	draw_style_box(under, rect)
	RefPaint.gradient(self, rect.grow(-3.0), _CORNER - 3.0, [top, low])


## The bronze post between the plate and the Ring's top clamp, wider at the Ring.
func _draw_post() -> void:
	var x: float = size.x * 0.5
	var top: float = size.y - 6.0
	var points: PackedVector2Array = [
		Vector2(x - 13, top),
		Vector2(x + 13, top),
		Vector2(x + 21, size.y + POST),
		Vector2(x - 21, size.y + POST)
	]
	draw_polygon(
		points, [RingPaint.BRONZE_LOW, RingPaint.BRONZE_LOW, RingPaint.BRONZE, RingPaint.BRONZE]
	)
	draw_line(points[0], points[3], RingPaint.BRONZE_HI, 1.5, true)
	draw_line(points[1], points[2], RingPaint.BRONZE_LOW, 1.5, true)
