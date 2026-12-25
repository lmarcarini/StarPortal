class_name StampPaint
extends RefCounted
## The hand stamps on the dossier's tray (owner, 2026-12-25): a turned handle lacquered in the
## ink's colour, a brass collar, a wooden mount with a paper label that carries the word as the
## stamp prints it, and the rubber under it; and the steel tray with an ink pad for each stamp.
## Drawing only.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Size of a stamp, in pixels.
const SIZE: Vector2 = Vector2(150, 190)
## The paper label on the mount, relative to the stamp.
const LABEL: Rect2 = Rect2(17, 111, 116, 44)
## Room the word leaves at each end of the label.
const LABEL_PAD: float = 12.0
## The word's largest and smallest size.
const WORD_PX: int = 28
const WORD_MIN_PX: int = 14
## The ink pad under a stamp, relative to it.
const PAD: Rect2 = Rect2(5, 142, 140, 40)

const _MOUNT: Rect2 = Rect2(8, 102, 134, 62)
const _RUBBER: Rect2 = Rect2(13, 164, 124, 9)
const _BRASS: Color = Color8(190, 150, 74)
const _GREY: Color = Color8(112, 108, 100)
## The turned handle and the collar, top to bottom: x is the half width, y the height.
const _HANDLE: PackedVector2Array = [
	Vector2(2, 6),
	Vector2(17, 10),
	Vector2(26, 22),
	Vector2(27, 34),
	Vector2(20, 48),
	Vector2(12, 60),
	Vector2(11, 72),
	Vector2(17, 84),
	Vector2(25, 92),
]
const _COLLAR: PackedVector2Array = [
	Vector2(27, 91), Vector2(30, 94), Vector2(30, 99), Vector2(27, 102)
]
const _LIGHT: Vector3 = Vector3(-0.42, 0.50, 0.76)
const _COLUMNS: int = 14
const _STEPS: int = 5


## The style of [param word] in [param ink], small enough for the label.
static func word_style(word: String, ink: Color) -> RefText:
	var style: RefText = RefText.make(RefText.LABEL, WORD_PX, ink, 3.0)
	return RefFit.shrunk(style, word, LABEL.size.x - LABEL_PAD * 2.0, WORD_MIN_PX)


## Draws a stamp of [param word] in [param ink] on [param item], raised by [param lift] pixels;
## greyed when [param is_off].
static func stamp(item: CanvasItem, word: String, ink: Color, lift: float, is_off: bool) -> void:
	_cast_shadow(item, lift)
	item.draw_set_transform(Vector2(0, -lift))
	var lacquer: Color = _GREY if is_off else ink
	_turned(item, _HANDLE, lacquer)
	_turned(item, _COLLAR, _GREY.lightened(0.15) if is_off else _BRASS)
	_mount(item, is_off)
	_label(item, word, Color(ink, 0.35) if is_off else ink)
	item.draw_set_transform(Vector2.ZERO)


## Draws the steel tray over [param rect], with an ink pad at each of [param pads] in the ink
## of the same place in [param inks].
static func tray(item: CanvasItem, rect: Rect2, pads: Array[Rect2], inks: PackedColorArray) -> void:
	DeskPaint.shadow(item, rect)
	DeskPaint.tiled(item, rect, DeskPaint.CABINET, Color(0.95, 0.95, 0.92))
	_bevel(item, rect, 0.22, 0.45)
	var floor_rect: Rect2 = rect.grow(-9.0)
	item.draw_rect(floor_rect, Color(0, 0, 0, 0.38))
	_bevel(item, floor_rect, -0.5, -0.14)
	for i: int in pads.size():
		item.draw_rect(pads[i], Color8(30, 29, 27))
		item.draw_rect(pads[i].grow(-4.0), inks[i].darkened(0.45))
		_bevel(item, pads[i], 0.16, 0.5)


static func _cast_shadow(item: CanvasItem, lift: float) -> void:
	var base := Rect2(_RUBBER.position.x, _RUBBER.position.y - 6, _RUBBER.size.x, 16)
	for i: int in 4:
		var ghost: Rect2 = Rect2(base.position + Vector2(3, 2 + lift * 0.4), base.size)
		item.draw_rect(ghost.grow(1.0 + i * (1.5 + lift * 0.2)), Color(0, 0, 0, 0.16))


static func _mount(item: CanvasItem, is_off: bool) -> void:
	item.draw_rect(_RUBBER, Color8(38, 34, 33))
	item.draw_rect(Rect2(_RUBBER.position, Vector2(_RUBBER.size.x, 3)), Color8(20, 18, 18))
	var tint: Color = Color(1.0, 0.98, 0.95) if is_off else Color(1.7, 1.45, 1.25)
	DeskPaint.tiled(item, _MOUNT, DeskPaint.WOOD, tint)
	var top: Color = Color(1, 0.92, 0.78, 0.22)
	var low: Color = Color(0, 0, 0, 0.42)
	var corners: PackedVector2Array = [
		_MOUNT.position,
		Vector2(_MOUNT.end.x, _MOUNT.position.y),
		_MOUNT.end,
		Vector2(_MOUNT.position.x, _MOUNT.end.y),
	]
	item.draw_polygon(corners, [top, top, low, low])
	_bevel(item, _MOUNT, 0.35, 0.5)


static func _label(item: CanvasItem, word: String, ink: Color) -> void:
	item.draw_rect(Rect2(LABEL.position + Vector2(1, 2), LABEL.size), Color(0, 0, 0, 0.35))
	item.draw_rect(LABEL, DeskPaint.SHEET)
	item.draw_texture_rect(DeskPaint.PAPER, LABEL, true, Color(1, 1, 1, 0.35))
	item.draw_rect(LABEL.grow(-4.0), ink, false, 2.0)
	word_style(word, ink).draw(item, LABEL.get_center() + Vector2(0, 1), word, "mm")


## A light top and left edge and a dark bottom and right one; a negative strength swaps them.
static func _bevel(item: CanvasItem, rect: Rect2, light: float, dark: float) -> void:
	var lit: Color = Color(1, 1, 1, light) if light >= 0.0 else Color(0, 0, 0, -light)
	var dim: Color = Color(0, 0, 0, dark) if dark >= 0.0 else Color(1, 1, 1, -dark)
	var right := Vector2(rect.end.x, rect.position.y)
	var left := Vector2(rect.position.x, rect.end.y)
	item.draw_line(rect.position, right, lit, 2.0)
	item.draw_line(rect.position, left, lit, 2.0)
	item.draw_line(left, rect.end, dim, 2.0)
	item.draw_line(right, rect.end, dim, 2.0)


## A round part turned on a lathe to [param outline], shaded in [param color].
static func _turned(item: CanvasItem, outline: PackedVector2Array, color: Color) -> void:
	var rings: PackedVector2Array = _smooth(outline)
	var points: PackedVector2Array = []
	var colors: PackedColorArray = []
	var indices: PackedInt32Array = []
	var wide: int = _COLUMNS + 1
	for row: int in rings.size():
		var before: Vector2 = rings[maxi(row - 1, 0)]
		var after: Vector2 = rings[mini(row + 1, rings.size() - 1)]
		var slope: Vector2 = (after - before).normalized()
		for column: int in wide:
			var across: float = sin((float(column) / _COLUMNS - 0.5) * PI)
			points.append(Vector2(SIZE.x * 0.5 + across * rings[row].x, rings[row].y))
			colors.append(_shade(color, across, slope))
			if row > 0 and column > 0:
				var at: int = row * wide + column
				indices.append_array([at - wide - 1, at - wide, at, at - wide - 1, at, at - 1])
	RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), indices, points, colors)
	_outline(item, rings)


static func _outline(item: CanvasItem, rings: PackedVector2Array) -> void:
	var edge: PackedVector2Array = []
	for ring: Vector2 in rings:
		edge.append(Vector2(SIZE.x * 0.5 - ring.x, ring.y))
	for i: int in range(rings.size() - 1, -1, -1):
		edge.append(Vector2(SIZE.x * 0.5 + rings[i].x, rings[i].y))
	edge.append(edge[0])
	item.draw_polyline(edge, Color(0.06, 0.04, 0.03, 0.8), 1.5, true)


## [param color] lit at [param across] (-1 left edge, 1 right edge) where the outline runs along
## [param slope].
static func _shade(color: Color, across: float, slope: Vector2) -> Color:
	var facing: float = sqrt(maxf(0.0, 1.0 - across * across))
	var normal := Vector3(across * slope.y, slope.x, facing * slope.y)
	var light: float = maxf(0.0, normal.dot(_LIGHT.normalized()))
	var body: Color = color * (0.30 + 0.95 * light)
	return Color(body.lerp(Color.WHITE, 0.55 * pow(light, 28.0)), 1.0)


static func _smooth(outline: PackedVector2Array) -> PackedVector2Array:
	var rings: PackedVector2Array = []
	var last: int = outline.size() - 1
	for i: int in last:
		var before: Vector2 = outline[maxi(i - 1, 0)]
		var after: Vector2 = outline[mini(i + 2, last)]
		for step: int in _STEPS:
			var weight: float = float(step) / _STEPS
			rings.append(outline[i].cubic_interpolate(outline[i + 1], before, after, weight))
	rings.append(outline[last])
	return rings
