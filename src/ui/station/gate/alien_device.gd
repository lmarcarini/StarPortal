class_name AlienDevice
extends Control
## The alien dialling device as a physical object, drawn behind the alien panel's keys: a
## heavy, mottled dark-bronze body with a lit bevelled rim hung on a dim stone wall, its
## shadow on the wall and a faint teal glow round it; the recessed face the glyphs sit on,
## shadowed at its edge and round the sphere; the curved address panel built into the top of
## the body, a socket for each lens. Geometry comes from [RadialLayout].
## Bible: docs/content/interface-rethink.md section 4 (Gate, Composing)

## Wall, body and face inks.
const WALL_LIT: Color = Color8(58, 54, 48)
const WALL_DARK: Color = Color8(14, 13, 12)
const BRONZE_HI: Color = Color8(106, 96, 76)
const BRONZE_LO: Color = Color8(15, 13, 10)
const BEVEL_HI: Color = Color8(184, 169, 131)
const FACE_MID: Color = Color8(22, 40, 42)
const FACE_EDGE: Color = Color8(5, 10, 11)
const AURA: Color = Color8(63, 191, 174)
const TICK: Color = Color8(63, 191, 174, 128)
## Points round a full circle.
const ROUND: int = 96

var _centre: Vector2 = Vector2.ZERO
var _radius: float = 0.0
var _seals: int = 8
var _wall: GradientTexture2D = _radial([WALL_LIT, Color8(37, 35, 31), WALL_DARK], 0.85)
var _bronze: GradientTexture2D = _linear([BRONZE_HI, Color8(58, 52, 40), BRONZE_LO])
var _face: GradientTexture2D = _radial([FACE_MID, Color8(11, 21, 23), FACE_EDGE], 0.7)
var _grain: NoiseTexture2D = _noise(0.6, 256)
var _mottle: NoiseTexture2D = _noise(0.012, 512)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grain.changed.connect(queue_redraw)
	_mottle.changed.connect(queue_redraw)


## Places the device: face of [param radius] at [param centre], [param seals] lens sockets.
func place(centre: Vector2, radius: float, seals: int) -> void:
	_centre = centre
	_radius = radius
	_seals = seals
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(_wall, Rect2(Vector2.ZERO, size), false)
	draw_texture_rect(_grain, Rect2(Vector2.ZERO, size), true, Color(1, 1, 1, 0.07))
	if _radius <= 0.0:
		return
	_draw_aura_and_shadow()
	_draw_body()
	_draw_face()


func _draw_aura_and_shadow() -> void:
	for step: int in 8:
		draw_circle(_centre, _radius * (1.5 - 0.06 * step), Color(AURA, 0.018))
	var drop: Vector2 = Vector2(_radius * 0.06, _radius * 0.13)
	for step: int in 8:
		draw_circle(_centre + drop, _radius * (1.16 - 0.012 * step), Color(0, 0, 0, 0.09))


func _draw_body() -> void:
	var body: float = _radius * RadialLayout.BODY
	var band: PackedVector2Array = _band(RadialLayout.ARC_IN, RadialLayout.ARC_OUT)
	var disc: PackedVector2Array = _circle(_centre, body)
	for shape: PackedVector2Array in [band, disc]:
		draw_colored_polygon(shape, Color.WHITE, _uvs(shape), _bronze)
		draw_colored_polygon(shape, Color(0.55, 0.5, 0.4, 0.35), _uvs(shape), _mottle)
		draw_polyline(shape + PackedVector2Array([shape[0]]), Color8(10, 9, 8), 3.0, true)
	var groove: float = _radius * (RadialLayout.ARC_OUT - 0.022)
	var half: float = RadialLayout.ARC_HALF - 0.03
	draw_arc(_centre, groove, -PI / 2.0 - half, -PI / 2.0 + half, 64, Color(BEVEL_HI, 0.35), 2.0)
	_draw_bevel(_radius * 1.034, 5.0)
	for seal: int in _seals:
		var at: Vector2 = RadialLayout.lamp_position(seal, _seals, _centre, _radius)
		var r: float = _radius * SealSlots.LENS + 4.0
		draw_circle(at, r, Color8(7, 6, 5))
		draw_arc(at, r, PI * 1.0, PI * 1.6, 16, Color(BEVEL_HI, 0.5), 2.0, true)


func _draw_face() -> void:
	var face: PackedVector2Array = _circle(_centre, _radius)
	draw_colored_polygon(face, Color.WHITE, _uvs(face), _face)
	for step: int in 6:
		var inset: float = step * _radius * 0.008
		draw_arc(_centre, _radius - inset, 0, TAU, ROUND, Color(0, 0, 0, 0.3 - step * 0.05), 6.0)
	var well: float = _radius * (RadialLayout.SPHERE + 0.05)
	for step: int in 6:
		draw_arc(_centre, well - step * 3.0, 0, TAU, ROUND, Color(0, 0, 0, 0.32 - step * 0.05), 6.0)
	for k: int in 72:
		var a: float = TAU * k / 72.0
		var length: float = _radius * (0.026 if k % 6 == 0 else 0.011)
		var outer: Vector2 = _centre + Vector2.from_angle(a) * _radius * 0.962
		draw_line(outer, outer - Vector2.from_angle(a) * length, TICK, 2.0, true)


## A rim lit from the top left: [param r] across, [param width] wide.
func _draw_bevel(r: float, width: float) -> void:
	var parts: int = 48
	for i: int in parts:
		var a: float = TAU * i / parts
		var lit: float = (cos(a - PI * 1.25) + 1.0) * 0.5
		var ink: Color = BRONZE_LO.lerp(BEVEL_HI, lit)
		draw_arc(_centre, r, a, a + TAU / parts + 0.01, 4, ink, width, true)


func _band(inner: float, outer: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var half: float = RadialLayout.ARC_HALF
	for i: int in 33:
		var a: float = -PI / 2.0 - half + 2.0 * half * i / 32.0
		points.append(_centre + Vector2.from_angle(a) * _radius * outer)
	for i: int in 33:
		var a: float = -PI / 2.0 + half - 2.0 * half * i / 32.0
		points.append(_centre + Vector2.from_angle(a) * _radius * inner)
	return points


func _uvs(points: PackedVector2Array) -> PackedVector2Array:
	var reach: float = _radius * RadialLayout.ARC_OUT
	var corner: Vector2 = _centre - Vector2(reach, reach)
	var out: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		out.append((point - corner) / (reach * 2.0))
	return out


static func _circle(centre: Vector2, r: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in ROUND:
		points.append(centre + Vector2.from_angle(TAU * i / ROUND) * r)
	return points


static func _linear(colours: Array[Color]) -> GradientTexture2D:
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = _gradient(colours)
	texture.fill_from = Vector2(0.15, 0.1)
	texture.fill_to = Vector2(0.85, 0.95)
	return texture


static func _radial(colours: Array[Color], reach: float) -> GradientTexture2D:
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = _gradient(colours)
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.45, 0.35)
	texture.fill_to = Vector2(0.45 + reach, 0.35)
	return texture


static func _gradient(colours: Array[Color]) -> Gradient:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray(colours)
	return gradient


static func _noise(frequency: float, side: int) -> NoiseTexture2D:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = frequency
	noise.fractal_octaves = 4
	var texture: NoiseTexture2D = NoiseTexture2D.new()
	texture.width = side
	texture.height = side
	texture.seamless = true
	texture.noise = noise
	return texture
