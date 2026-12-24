class_name UshenPortrait
extends RefCounted
## The Ushen, who tend the dead worlds: tall and stooped, so the back rises behind the head,
## with skin like bark that splits into a broken crown, deep amber eyes, no visible nose, and
## a cloth over the mouth, because a Ring is always near when we see them. Lampbearers hold a
## lit lamp in four long fingers.
## Bible: docs/content/portraits.md ("Other peoples")

const EYE_Y: int = 37
const BARKS: Array[String] = ["#7d6a58", "#6b6258", "#8a7763", "#5e5148", "#77705f"]
const EYES: Array[String] = ["#c98a34", "#b9a04a", "#b86a40", "#93a066"]
const VEILS: Array[String] = ["#a8603e", "#b3a487", "#7f8c78", "#9c8a4e", "#8c5058"]
const TRIMS: Array[String] = ["#dcc79a", "#7a3b2c", "#e0d3b0", "#4a3c34", "#d8c8a8"]
const ROBES: Array[String] = ["#4b5664", "#4c564e", "#5a4a42", "#55506a", "#5c5844"]
const LICHEN := "#93a07c"
const PUPIL := Color8(22, 14, 12)
const FLAME := Color(1.0, 0.72, 0.34)

var _canvas: PortraitCanvas = null
var _noise: AlienNoise = null
var _head: AlienForm = null
var _bark := PackedColorArray()
var _lichen := PackedColorArray()


func _init(canvas: PortraitCanvas) -> void:
	_canvas = canvas
	_noise = AlienNoise.new(canvas.rng)
	_bark = PortraitTones.cloth(BARKS[_trait("bark")])
	_lichen = PortraitTones.mixed(_bark, PortraitTones.cloth(LICHEN), 0.6)
	var wide: float = _trait("width") - 1.0
	_head = (
		AlienForm
		. new(
			[
				Vector3(13, 37, 48),
				Vector3(18, 32.5, 52.5),
				Vector3(26, 28.5 - wide, 56.5 + wide),
				Vector3(33, 26.5 - wide, 58 + wide),
				Vector3(43, 28 - wide, 56.5 + wide),
				Vector3(52, 32, 52.5),
				Vector3(60, 35, 48.5),
				Vector3(65, 38, 45.5),
			],
			15.0,
			Vector2(9, 7)
		)
	)


## Paints the whole portrait, back to front.
func draw() -> void:
	_draw_cloak()
	_draw_neck()
	_draw_crown()
	_draw_head()
	for s: int in [-1, 1]:
		_draw_eye(s)
	_draw_veil()
	if _canvas.trait_of("role") == "lampbearer":
		_draw_lamp()


func _trait(key: String) -> int:
	return int(str(_canvas.record.get(key, 0)))


## The stooped back: the cloak's line climbs to a hump behind the head.
func _draw_cloak() -> void:
	var mask: PortraitMask = (
		AlienGarb
		. torso(
			_canvas,
			[
				Vector2(5, 96),
				Vector2(10, 85),
				Vector2(20, 76),
				Vector2(34, 70),
				Vector2(48, 60),
				Vector2(62, 51),
				Vector2(74, 54),
				Vector2(84, 66),
				Vector2(91, 82),
				Vector2(94, 96),
			],
			17.0
		)
	)
	for k: int in 6:
		var from := Vector2(56 + k * 6 + _noise.line(k * 3.1) * 3, 58 + absf(k - 1.5) * 4)
		AlienGarb.fold(_canvas, from, Vector2(50 + k * 9, 97), 0.2)
	for k: int in 3:
		AlienGarb.fold(_canvas, Vector2(28 - k * 6, 77 + k * 3), Vector2(24 - k * 7, 97), 0.18)
	_canvas.torso.bake()
	_canvas.cloth(mask, PortraitTones.cloth(ROBES[_trait("robe")]))


func _draw_neck() -> void:
	var neck := AlienForm.new(
		[Vector3(50, 34, 56), Vector3(66, 34, 55), Vector3(80, 30, 56), Vector3(97, 24, 60)],
		9.0,
		Vector2(1, 1)
	)
	neck.shade(func(x: int, y: int) -> float: return _grain(neck, x, y) - 0.2)
	neck.paint(_canvas, func(_x: int, _y: int) -> PackedColorArray: return _bark)


## The bark's light: long ridges that run up the head, split by a few dark cracks.
func _grain(form: AlienForm, x: int, y: int) -> float:
	var along: float = form.across(x, y) * 5.2 + _noise.line(y * 0.09 + 40.0) * 1.6
	var ridge: float = _noise.line(along * 1.5) - 0.5
	var crack: float = absf(fposmod(along + _noise.line(y * 0.16) * 0.7, 1.7) - 0.85)
	var broken: bool = _noise.surface(along * 0.5 + 9.0, y * 0.13) > 0.42
	return ridge * 0.24 - (0.2 if crack < 0.13 and broken else 0.0)


## The broken crown: slabs of bark that stand up past the skull, tallest where the head is.
func _draw_crown() -> void:
	var kind: int = _trait("crown")
	var x: int = 30
	var slab: int = 0
	while x < 55:
		var wide: int = 2 + int(_noise.line(slab * 1.7 + 3.0) * 4.0)
		var t: float = (x + wide * 0.5 - 42.5) / 13.0
		var tall: float = 4.0 + _noise.line(slab * 2.3) * 10.0
		if kind == 1:
			tall += 5.0 * clampf(t + 0.3, 0.0, 1.0)
		elif kind == 2:
			tall *= 0.4 + 0.9 * absf(t)
		if _canvas.trait_of("role") == "elder":
			tall += 3.0
		_draw_slab(Vector2i(x, wide), 14.0 + t * t * 13.0 - tall, 0.62 - t * 0.2)
		x += wide
		slab += 1


## One slab over columns [param span].x and on for .y; its top is a slanted break near row
## [param from], and it leans outward from the skull.
func _draw_slab(span: Vector2i, from: float, light: float) -> void:
	var lean: float = (span.x + span.y * 0.5 - 42.5) * 0.018
	for k: int in span.y:
		var first: int = maxi(1, int(from + absf(k - span.y * 0.35) * 1.8))
		for y: int in range(first, 30):
			var value: float = light + (0.14 if k == 0 else 0.0)
			value -= 0.3 if k == span.y - 1 else 0.0
			value += (_noise.surface(span.x + k * 0.9, y * 0.22) - 0.5) * 0.22
			var x: int = span.x + k + roundi(lean * maxi(0, 20 - y))
			_canvas.dot(x, y, _bark[PortraitTones.step_of(value)])


func _draw_head() -> void:
	var relief: PortraitRelief = _head.relief
	for s: int in [-1, 1]:
		var x: float = 42 + s * 8.5
		relief.bump(Vector2(x + s * 1.0, EYE_Y - 7), Vector2(5.0, 2.0), 2.6)
		relief.bump(Vector2(x, EYE_Y), Vector2(4.6, 3.6), -3.6)
		relief.glow(Vector2(x, EYE_Y), Vector2(5.0, 3.6), -0.2)
		relief.bump(Vector2(x + s * 2.0, EYE_Y + 9), Vector2(3.0, 2.6), 1.8)
	# A ridge runs down between the eyes, where we would have a nose.
	for k: int in 10:
		relief.bump(Vector2(42, 24 + k * 2.4), Vector2(1.8, 1.6), 0.8)
	_head.shade(func(x: int, y: int) -> float: return _grain(_head, x, y))
	_head.paint(_canvas, _skin_at)


## Bark, with lichen in patches on the brow and temples of those who have it.
func _skin_at(x: int, y: int) -> PackedColorArray:
	var much: float = 0.62 - 0.1 * _trait("lichen")
	if _trait("lichen") > 0 and _noise.surface(x * 0.21 + 60.0, y * 0.17) > much and y < 34:
		return _lichen
	return _bark


## A large almond eye, dark almost to its edges, that droops at the outer corner under a heavy
## lid; the far one is a pixel narrower.
func _draw_eye(s: int) -> void:
	var tones: PackedColorArray = PortraitTones.cloth(EYES[_trait("eye")])
	var at := Vector2i(42 + s * 8 + (1 if s < 0 else 0), EYE_Y)
	var half: int = 5 if s > 0 else 4
	for dx: int in range(-half, half + 1):
		var t: float = absf(dx) / (half + 0.6)
		var drop: int = 1 if dx * s >= half - 2 else 0
		var up: int = roundi(2.6 * sqrt(1.0 - t * t))
		var down: int = roundi(2.9 * (1.0 - t * t))
		for dy: int in range(-up, down + 1):
			var from: float = Vector2(dx * 0.85, dy).length()
			var colour: Color = PUPIL if from < 2.4 else tones[1 if dy < 0 else 3]
			if dy == down and absi(dx) < 3:
				colour = tones[5]
			_canvas.dot(at.x + dx, at.y + dy + drop, colour)
		_canvas.dot(at.x + dx, at.y - up - 1 + drop, _bark[0])
		_canvas.dot(at.x + dx, at.y - up - 2 + drop, _bark[5 if s < 0 else 4])
		_canvas.blend(at.x + dx, at.y + down + 1 + drop, _bark[6], 0.35)
	_canvas.dot(at.x - 1, at.y - 1, Color8(255, 240, 205))
	_canvas.dot(at.x + 1, at.y + 1, tones[4])


## The cloth over the mouth: drawn tight from cheek to cheek, then falling loose over the neck
## and chest to a point.
func _draw_veil() -> void:
	var tones: PackedColorArray = PortraitTones.cloth(VEILS[_trait("veil")])
	var trim: PackedColorArray = PortraitTones.cloth(TRIMS[_trait("veil")])
	var veil := (
		AlienForm
		. new(
			[
				Vector3(43, 26, 58.5),
				Vector3(52, 27.5, 57.5),
				Vector3(61, 27, 58),
				Vector3(70, 22, 63),
				Vector3(78, 20, 64),
				Vector3(86, 27, 57),
				Vector3(95, 39, 45),
			],
			12.0,
			Vector2(1, 2)
		)
	)
	veil.relief.bump(Vector2(41.5, 55), Vector2(6, 6), 3.4)
	veil.relief.bump(Vector2(41.5, 66), Vector2(12, 2.5), -2.4)
	veil.shade(_veil_light.bind(veil))
	for y: int in range(43, 96):
		for x: int in range(ceili(veil.left_at(y)), floori(veil.right_at(y)) + 1):
			_draw_thread(veil, Vector2i(x, y), tones, trim)


## One pixel of the veil. Its upper edge sags between the cheeks and has a stitched band; the
## lower edge has another.
func _draw_thread(
	veil: AlienForm, at: Vector2i, tones: PackedColorArray, trim: PackedColorArray
) -> void:
	var t: float = veil.across(at.x, at.y)
	var from: float = at.y - 43.0 - 4.0 * (1.0 - t * t)
	if from < 0.0:
		return
	var band: bool = from < 3.0
	var here: PackedColorArray = trim if band and (int(from) != 1 or at.x % 4 < 2) else tones
	if at.y > 76 and absf(t) > 0.86 and absf(t) < 0.95:
		here = trim
	var value: float = veil.relief.light(at.x, at.y) + (0.06 if band else 0.0)
	_canvas.dot(at.x, at.y, here[PortraitTones.step_of(value)])
	if from < 1.0:
		_canvas.blend(at.x, at.y - 1, Color.BLACK, 0.4)


## Swags across the throat, folds down the chest.
func _veil_light(x: int, y: int, veil: AlienForm) -> float:
	var t: float = veil.across(x, y)
	var loose: float = clampf((y - 66) / 10.0, 0.0, 1.0)
	var hang: float = (_noise.line(t * 4.2 + 80.0 + sin(y * 0.05) * 0.5) - 0.5) * 0.34 * loose
	var swag: float = sin((y + t * t * 13.0 + _noise.line(t * 2.0) * 3.0) * 0.72)
	var tight: float = clampf((y - 51) / 6.0, 0.0, 1.0) * (1.0 - loose * 0.5)
	return hang + swag * 0.1 * tight


## A clay lamp in one hand, and its light on everything near it.
func _draw_lamp() -> void:
	var at := Vector2(19, 80)
	AlienGarb.glow(_canvas, at - Vector2(0, 6), 46.0, FLAME)
	var clay: PackedColorArray = PortraitTones.cloth("#8a5638")
	for y: int in range(80, 90):
		var half: float = 9.0 - pow(maxf(0.0, y - 81), 1.6) * 0.16
		for x: int in range(ceili(at.x - half), floori(at.x + half) + 1):
			var value: float = 0.6 - (x - at.x) * 0.035 - (y - 80) * 0.02
			value += 0.25 if y == 80 else 0.0
			_canvas.dot(x, y, clay[PortraitTones.step_of(value)])
	_draw_flame(at)
	# Four fingers: the thumb side in front of the bowl, long and jointed.
	for k: int in 4:
		_draw_finger(Vector2(30 - k * 5.0, 97), Vector2(27 - k * 5.4, 83 + absi(k - 1)))


func _draw_flame(at: Vector2) -> void:
	for y: int in range(67, 80):
		var t: float = (y - 67) / 12.0
		var half: float = 3.4 * sin(PI * pow(t, 1.5) * 0.86) + 0.3
		for x: int in range(ceili(at.x - half), floori(at.x + half) + 1):
			var core: float = absf(x - at.x) / half
			var colour := Color8(255, 176, 66) if core > 0.55 or t < 0.35 else Color8(255, 238, 178)
			_canvas.dot(x, y, colour)


func _draw_finger(root: Vector2, tip: Vector2) -> void:
	for k: int in 20:
		var t: float = k / 19.0
		var at: Vector2 = root.lerp(tip, t) + Vector2(sin(t * PI) * 1.6, 0)
		var knuckle: float = 0.1 if absf(t - 0.5) < 0.08 else 0.0
		for dx: int in range(-1, 3):
			var value: float = [0.72, 0.6, 0.42, 0.14][dx + 1] + knuckle
			if t > 0.92 and (dx == -1 or dx == 2):
				continue
			_canvas.dot(roundi(at.x) + dx, roundi(at.y), _bark[PortraitTones.step_of(value)])
