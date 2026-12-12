class_name PanelPaint
extends RefCounted
## Painting for the portal console (PortalConsole and its bays): brushed dark steel with bevels,
## recessed bays, screws, vents, small status LEDs and phosphor screens with a glow. Darker and
## less saturated than the keys, so the console reads as heavy equipment, not a toy.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## Steel, from the lit face down to the shadowed recess.
const FACE_TOP: Color = Color8(58, 61, 63)
const FACE_BOTTOM: Color = Color8(36, 38, 40)
const RECESS: Color = Color8(14, 15, 16)
const SEAM: Color = Color8(8, 8, 9)
const HIGHLIGHT: Color = Color(1, 1, 1, 0.16)
## The worn paint whose scratches give the steel its wear (CC0, ambientCG), and the size the
## wear and brushing tile at.
const WEAR_SOURCE: Texture2D = preload(
	"res://art/3d/textures/PaintedMetal004/PaintedMetal004_1K-JPG_Color.jpg"
)
const TILE: int = 384
## Screen phosphor and its glass.
const PHOSPHOR: Color = Color8(127, 214, 138)
const GLASS: Color = Color8(8, 20, 12)

static var _wear: ImageTexture = null
static var _brush: ImageTexture = null


## A steel face over [param rect]: a vertical gradient, brushed and scratched (metal), a lit top
## edge and a dark bottom one.
static func face(item: CanvasItem, rect: Rect2) -> void:
	RefPaint.gradient(item, rect, 3.0, [FACE_TOP, FACE_BOTTOM])
	metal(item, rect, 1.0)
	item.draw_line(
		rect.position + Vector2(2, 1), Vector2(rect.end.x - 2, rect.position.y + 1), HIGHLIGHT, 2.0
	)
	item.draw_line(
		Vector2(rect.position.x + 2, rect.end.y - 1),
		rect.end - Vector2(2, 1),
		Color(0, 0, 0, 0.5),
		2.0
	)


## Brushed-steel streaks and scratched wear over [param rect], at [param strength] (0 to 1).
static func metal(item: CanvasItem, rect: Rect2, strength: float) -> void:
	item.draw_texture_rect(_brushed(), rect, true, Color(1, 1, 1, 0.1 * strength))
	item.draw_texture_rect(_worn(), rect, true, Color(0.75, 0.8, 0.85, 0.14 * strength))
	RefPaint.grain(item, rect.grow(-2.0), 1.2)


## The scratches of the worn paint as light marks on transparency, made once.
static func _worn() -> ImageTexture:
	if _wear != null:
		return _wear
	var image: Image = WEAR_SOURCE.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(TILE, TILE)
	for y: int in TILE:
		for x: int in TILE:
			var c: Color = image.get_pixel(x, y)
			var scratch: float = clampf((c.g - 0.25) * 2.2, 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, scratch))
	_wear = ImageTexture.create_from_image(image)
	return _wear


## Fine horizontal brushing streaks, made once from a seeded generator.
static func _brushed() -> ImageTexture:
	if _brush != null:
		return _brush
	var image: Image = Image.create(TILE, 64, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4021
	for y: int in 64:
		var row: float = rng.randf()
		for x: int in TILE:
			var v: float = clampf(row + rng.randf_range(-0.15, 0.15), 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, v))
	_brush = ImageTexture.create_from_image(image)
	return _brush


## A recess cut into the face over [param rect]: dark, with its upper and left inner walls in
## shadow and a lit lower lip.
static func recess(item: CanvasItem, rect: Rect2) -> void:
	item.draw_rect(rect.grow(2.0), SEAM)
	item.draw_rect(rect, RECESS)
	item.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6.0)), Color(0, 0, 0, 0.6))
	item.draw_rect(Rect2(rect.position, Vector2(5.0, rect.size.y)), Color(0, 0, 0, 0.4))
	item.draw_line(
		Vector2(rect.position.x, rect.end.y + 2),
		Vector2(rect.end.x, rect.end.y + 2),
		HIGHLIGHT,
		1.5
	)


## A screw head at [param at].
static func screw(item: CanvasItem, at: Vector2) -> void:
	item.draw_circle(at, 4.5, SEAM)
	item.draw_circle(at, 3.5, Color8(92, 95, 97))
	item.draw_line(at + Vector2(-2.5, -1), at + Vector2(2.5, 1), SEAM, 1.2)


## Four screws in the corners of [param rect], [param inset] in.
static func screws(item: CanvasItem, rect: Rect2, inset: float = 9.0) -> void:
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at: Vector2 = rect.position + rect.size * corner
		screw(item, at + Vector2(inset - 2.0 * inset * corner.x, inset - 2.0 * inset * corner.y))


## A vent of horizontal slots over [param rect].
static func vent(item: CanvasItem, rect: Rect2) -> void:
	var y: float = rect.position.y + 3.0
	while y < rect.end.y - 2.0:
		item.draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), SEAM, 3.0)
		item.draw_line(Vector2(rect.position.x, y + 2), Vector2(rect.end.x, y + 2), HIGHLIGHT, 1.0)
		y += 8.0


## A small LED at [param at] in [param ink], lit when [param on].
static func led(item: CanvasItem, at: Vector2, ink: Color, on: bool) -> void:
	item.draw_circle(at, 5.0, SEAM)
	if not on:
		item.draw_circle(at, 3.5, ink.darkened(0.75))
		return
	for i: int in 4:
		item.draw_circle(at, 4.0 + 3.0 * float(4 - i), Color(ink, 0.06))
	item.draw_circle(at, 3.5, ink)
	item.draw_circle(at + Vector2(-1, -1), 1.2, Color(1, 1, 1, 0.8))


## A phosphor screen over [param rect]: bezel, dark glass, a faint glow and scanlines. Draw
## the screen's contents after it; [method scanlines] goes over them.
static func screen(item: CanvasItem, rect: Rect2, lit: bool) -> void:
	item.draw_polygon(RefPaint.rounded(rect.grow(7.0), 6.0), [SEAM])
	item.draw_polygon(RefPaint.rounded(rect.grow(5.0), 5.0), [Color8(30, 32, 33)])
	item.draw_polygon(RefPaint.rounded(rect, 4.0), [GLASS])
	if lit:
		item.draw_polygon(RefPaint.rounded(rect.grow(-6.0), 8.0), [Color(PHOSPHOR, 0.05)])


## Scanlines and a glass sheen over a screen at [param rect].
static func scanlines(item: CanvasItem, rect: Rect2) -> void:
	var y: float = rect.position.y
	while y < rect.end.y:
		item.draw_line(
			Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color(0, 0, 0, 0.25), 1.0
		)
		y += 3.0
	var sheen: PackedVector2Array = [
		rect.position,
		rect.position + Vector2(rect.size.x * 0.45, 0),
		rect.position + Vector2(rect.size.x * 0.25, rect.size.y * 0.5),
		rect.position + Vector2(0, rect.size.y * 0.5)
	]
	item.draw_colored_polygon(sheen, Color(1, 1, 1, 0.035))


## A stencilled word [param text] at [param at], left aligned, [param px] high.
static func stencil(item: CanvasItem, at: Vector2, text: String, px: int = 15) -> void:
	item.draw_string(
		RefText.LABEL, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0.85, 0.84, 0.78, 0.55)
	)
