class_name RingPaint
extends RefCounted
## The materials of the Ring overlay, drawn in code on any CanvasItem: the bronze disc, the
## bronze capsule, the lit lens and the dark fades at the screen's edges. Words over the scene
## have no plate: they use [method RefText.draw_soft]. Controls are stone and bronze; things to read
## are paper. Pure drawing: no state.
## Bible: docs/content/interface-reference.md section 4 (the Ring overlay)

const BRONZE: Color = Color8(150, 106, 52)
const BRONZE_HI: Color = Color8(214, 168, 98)
const BRONZE_LOW: Color = Color8(74, 48, 22)
const FACE: Color = Color8(36, 32, 27)
const FACE_LOW: Color = Color8(20, 18, 16)
const CHARGE: Color = Color8(143, 214, 255)
const CHARGE_GLOW: Color = Color8(62, 166, 255)
## The charge when the capacitors are too few for the chosen dial.
const CHARGE_SHORT: Color = Color8(242, 116, 88)
const CHARGE_EMPTY: Color = Color8(28, 42, 51)
## Pixels of the disc picture (drawn once, scaled down).
const _DISC_PX: int = 128
const _RIM: float = 0.13

static var _discs: Dictionary[bool, ImageTexture] = {}


## A bronze-rimmed disc of radius [param r] at [param centre]; [param lit] fills it with amber
## light.
static func disc(item: CanvasItem, centre: Vector2, r: float, lit: bool = false) -> void:
	for i: int in 4:
		item.draw_circle(centre + Vector2(0, 3), r + 1.0 + i * 1.5, Color(0, 0, 0, 0.16))
	if lit:
		glow(item, centre, r, RefPaint.AMBER)
	if not _discs.has(lit):
		_discs[lit] = _make_disc(lit)
	item.draw_texture_rect(_discs[lit], Rect2(centre - Vector2(r, r), Vector2(r, r) * 2.0), false)


## A soft halo of [param ink] round a light of radius [param r] at [param centre].
static func glow(item: CanvasItem, centre: Vector2, r: float, ink: Color) -> void:
	for i: int in 8:
		item.draw_circle(centre, r * (1.05 + i * 0.11), Color(ink, 0.05))


## A lit lens of radius [param r] at [param centre] in amber glass.
static func lens(item: CanvasItem, centre: Vector2, r: float) -> void:
	for i: int in 10:
		item.draw_circle(centre, r * (1.1 + i * 0.22), Color(1.0, 0.55, 0.12, 0.055))
	var steps: int = 9
	for i: int in steps:
		var t: float = float(i) / (steps - 1)
		var ink: Color = Color8(178, 78, 8).lerp(Color8(255, 196, 96), t)
		item.draw_circle(
			centre - Vector2(1.5, 2.0) * t, r * (1.0 - 0.62 * t), ink, true, -1.0, true
		)
	item.draw_circle(centre - Vector2(2.0, 3.0), r * 0.24, Color8(255, 246, 216))


## A bronze-rimmed capsule over [param rect]; [param corner] rounds its corners less than fully.
static func capsule(item: CanvasItem, rect: Rect2, corner: float = 999.0) -> void:
	var r: float = minf(rect.size.y * 0.5, corner)
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = FACE
	box.set_corner_radius_all(int(r))
	box.set_border_width_all(3)
	box.border_color = BRONZE
	box.shadow_color = Color(0, 0, 0, 0.55)
	box.shadow_size = 7
	box.shadow_offset = Vector2(0, 3)
	item.draw_style_box(box, rect)
	var y: float = rect.position.y + 1.0
	item.draw_line(
		Vector2(rect.position.x + r, y), Vector2(rect.end.x - r, y), BRONZE_HI, 1.5, true
	)


## The name [param words] on a small dark plate standing on [param foot] (its bottom centre).
static func name_over(item: CanvasItem, foot: Vector2, words: String) -> void:
	var style: RefText = RefText.make(RefText.LABEL, 22, RefPaint.AMBER_HI, 1.0)
	var room: Vector2 = Vector2(style.width(words) + 24.0, 32.0)
	var rect: Rect2 = Rect2(foot - Vector2(room.x * 0.5, room.y), room)
	plate(item, rect)
	style.draw(item, rect.get_center(), words, "mm")


## The small dark plate with a bronze edge that names stand on, over [param rect].
static func plate(item: CanvasItem, rect: Rect2) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(FACE_LOW, 0.94)
	box.border_color = BRONZE
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	item.draw_style_box(box, rect)


## A vertical fade over [param rect] from [param top] to [param bottom] darkness (0 to 1).
static func fade(item: CanvasItem, rect: Rect2, top: float, bottom: float) -> void:
	var points: PackedVector2Array = [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y)
	]
	var up: Color = Color(0.02, 0.02, 0.025, top)
	var low: Color = Color(0.02, 0.02, 0.025, bottom)
	item.draw_polygon(points, [up, up, low, low])


## A soft darkness of [param strength] behind words over [param rect], with no edge to be seen.
static func soft_dark(item: CanvasItem, rect: Rect2, strength: float) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0)
	box.set_corner_radius_all(int(rect.size.y * 0.5))
	box.shadow_color = Color(0.02, 0.02, 0.025, strength)
	box.shadow_size = 18
	item.draw_style_box(box, rect.grow(-9.0))


static func _make_disc(lit: bool) -> ImageTexture:
	var image: Image = Image.create(_DISC_PX, _DISC_PX, true, Image.FORMAT_RGBA8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	for y: int in _DISC_PX:
		for x: int in _DISC_PX:
			var p: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5)) / (_DISC_PX * 0.5) - Vector2.ONE
			image.set_pixel(x, y, _disc_pixel(p, lit, rng.randf_range(-0.02, 0.02)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## The colour at [param p] (-1 to 1) of the disc: rim lit from above, a groove, the face.
static func _disc_pixel(p: Vector2, lit: bool, noise: float) -> Color:
	var d: float = p.length()
	var edge: float = 2.0 / _DISC_PX
	var alpha: float = clampf((1.0 - d) / edge, 0.0, 1.0)
	var face: float = 1.0 - _RIM
	var ink: Color = FACE.lerp(FACE_LOW, clampf(p.y * 0.5 + 0.5, 0.0, 1.0))
	if lit:
		ink = Color8(255, 206, 118).lerp(
			Color8(188, 112, 26), clampf(d * 0.8 + p.y * 0.3, 0.0, 1.0)
		)
	if d > face:
		var light: float = -p.y / maxf(d, 0.01)
		ink = BRONZE.lerp(BRONZE_HI, light) if light > 0.0 else BRONZE.lerp(BRONZE_LOW, -light)
		ink = ink.lerp(BRONZE_LOW, clampf((d - 0.94) / 0.06, 0.0, 1.0) * 0.6)
	var groove: float = clampf(1.0 - absf(d - face) / 0.035, 0.0, 1.0)
	ink = ink.lerp(Color8(12, 9, 6), groove * 0.85)
	return Color(ink.r + noise, ink.g + noise, ink.b + noise, alpha)
