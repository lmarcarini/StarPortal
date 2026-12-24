class_name OruPortrait
extends RefCounted
## The Oru, traders of the rivers and seas: low and broad, no neck to speak of, with smooth wet
## skin, dark on top and pale at the throat, small eyes set far apart, a very wide mouth and a
## fin at each side of the head. They wear what they trade: strings of beads, shells and coins
## over a patched coat, rings through the fins.
## Bible: docs/content/portraits.md ("Other peoples")

const EYE_Y: int = 47
const MOUTH_Y: int = 63
const HIDES: Array[String] = ["#46646a", "#4d5f74", "#606a4e", "#6a5562", "#5a6260"]
const BELLIES: Array[String] = ["#b5ad92", "#adb2b4", "#b8ab84", "#bba198", "#aab29e"]
const EYES: Array[String] = ["#b8923a", "#a8a878", "#b0683a", "#7a9c90"]
const FINS: Array[String] = ["#8a5446", "#6e5a78", "#8a7040", "#84485a", "#5a7a70"]
const COATS: Array[String] = ["#7a4a2e", "#5a5a30", "#6a3444", "#3c4c6a", "#7a6a48"]
const PATCHES: Array[String] = ["#a88a44", "#4a6a6a", "#8a5a3a", "#80404a"]
const GOLD := "#c9a040"
const _STRINGS: Array[Array] = [
	["#d8cfb8", "#d8cfb8", "#a83c30"], ["#c9a040"], ["#3f8a8a", "#d8cfb8"], ["#b05a2c", "#50382c"]
]

var _canvas: PortraitCanvas = null
var _noise: AlienNoise = null
var _head: AlienForm = null
var _hide := PackedColorArray()
var _dark := PackedColorArray()
var _belly := PackedColorArray()


func _init(canvas: PortraitCanvas) -> void:
	_canvas = canvas
	_noise = AlienNoise.new(canvas.rng)
	var hide: String = HIDES[_trait("hide")]
	_hide = PortraitTones.cloth(hide)
	_dark = PortraitTones.cloth(Color.html(hide).darkened(0.35).to_html(false))
	_belly = PortraitTones.cloth(BELLIES[_trait("hide")], 0.8)
	var wide: float = _trait("width") * 1.5 - 1.5
	_head = (
		AlienForm
		. new(
			[
				Vector3(29, 35, 60),
				Vector3(33, 26 - wide, 69 + wide),
				Vector3(41, 20 - wide, 75 + wide),
				Vector3(50, 19 - wide, 76 + wide),
				Vector3(61, 15.5 - wide, 79.5 + wide),
				Vector3(70, 19 - wide, 76 + wide),
				Vector3(78, 29, 66),
				Vector3(81, 36, 59),
			],
			19.0,
			Vector2(10, 9)
		)
	)


## Paints the whole portrait, back to front.
func draw() -> void:
	_draw_coat()
	for s: int in [-1, 1]:
		_draw_fin(s)
	_draw_head()
	for s: int in [-1, 1]:
		_draw_eye(s)
	_draw_mouth()
	_draw_goods()


func _trait(key: String) -> int:
	return int(str(_canvas.record.get(key, 0)))


func _draw_coat() -> void:
	var mask: PortraitMask = (
		AlienGarb
		. torso(
			_canvas,
			[
				Vector2(0, 88),
				Vector2(6, 80),
				Vector2(18, 73),
				Vector2(34, 70),
				Vector2(62, 70),
				Vector2(78, 73),
				Vector2(90, 80),
				Vector2(95, 88),
			],
			18.0
		)
	)
	for s: int in [-1, 1]:
		for k: int in 3:
			var x: float = 48 + s * (26 + k * 7)
			AlienGarb.fold(_canvas, Vector2(x, 78 + k * 2), Vector2(x + s * 2, 97), 0.16)
	_canvas.torso.bake()
	_canvas.cloth(mask, PortraitTones.cloth(COATS[_trait("coat")]))
	_draw_patches(mask)


## Squares of other cloth sewn on, each with its stitches.
func _draw_patches(coat: PortraitMask) -> void:
	for k: int in 3:
		var x: int = [7, 74, 86][k] + int(_noise.line(k * 5.0) * 4.0)
		var y: int = [86, 80, 90][k]
		var colour: String = PATCHES[(k + _trait("coat") + _trait("hide")) % PATCHES.size()]
		var patch: PortraitMask = PortraitMask.rect(x, y, x + 8, y + 7).intersect(coat)
		_canvas.cloth(patch, PortraitTones.cloth(colour), 0.02)
		for i: int in range(0, 9, 2):
			if patch.has(x + i, y):
				_canvas.blend(x + i, y, Color8(226, 214, 180), 0.6)


## A fan of rays with skin between them, wider or longer from one trader to the next.
func _draw_fin(s: int) -> void:
	var tones: PackedColorArray = PortraitTones.cloth(FINS[_trait("hide")])
	var root := Vector2(_head.right_at(55) - 3 if s > 0 else _head.left_at(55) + 3, 56)
	var long: float = 14.0 + _trait("fin") * 2.5
	for y: int in range(28, 76):
		for x: int in range(2, 94):
			var from: Vector2 = Vector2(x, y) - root
			if from.x * s <= 0.0:
				continue
			var angle: float = atan2(-from.y, from.x * s)
			if angle < -0.75 or angle > 1.25:
				continue
			var ray: float = (angle + 0.75) / 2.0 * 5.0
			var tip: float = absf(ray - roundf(ray)) * 2.0
			var reach: float = (
				long * (0.8 + 0.35 * sin((angle + 0.75) / 2.0 * PI)) - tip * tip * 4.0
			)
			if from.length() > reach:
				continue
			var value: float = 0.44 - s * 0.08 + from.length() / long * 0.12
			value += 0.26 if tip < 0.22 else -0.06
			_canvas.dot(x, y, tones[PortraitTones.step_of(value)])
	var gold: PackedColorArray = PortraitTones.cloth(GOLD)
	for k: int in 1 + _trait("fin"):
		var at: Vector2 = root + Vector2(s * (8.0 + k * 1.5), 5.0 - k * 6.0)
		AlienGarb.ring(_canvas, at, Vector2(1.0, 2.3), gold)


func _draw_head() -> void:
	var relief: PortraitRelief = _head.relief
	for s: int in [-1, 1]:
		var x: float = 47 + s * 18
		relief.bump(Vector2(x, EYE_Y - 1), Vector2(5.5, 5.0), 4.4)
		relief.bump(Vector2(x - s * 9, EYE_Y + 3), Vector2(4.0, 6.0), -1.0)
		relief.bump(Vector2(47 + s * 14, MOUTH_Y - 5), Vector2(8.0, 3.5), 1.8)
		relief.bump(Vector2(47 + s * 5, 55), Vector2(2.4, 1.6), 1.1)
	relief.bump(Vector2(47, MOUTH_Y + 5), Vector2(17.0, 3.0), 1.8)
	relief.bump(Vector2(47, MOUTH_Y), Vector2(22.0, 1.4), -1.4)
	# Loose skin: folds at the throat, pouches under the eyes, a crease beside the mouth.
	for y: int in [71, 74, 77]:
		relief.glow(Vector2(47, y), Vector2(17.0 - (y - 71), 0.8), -0.14)
	for s: int in [-1, 1]:
		relief.bump(Vector2(47 + s * 17, EYE_Y + 7), Vector2(5.0, 1.2), 1.2)
		relief.glow(Vector2(47 + s * 17, EYE_Y + 9), Vector2(5.0, 0.8), -0.12)
		relief.bump(Vector2(47 + s * 27, MOUTH_Y + 4), Vector2(3.5, 4.0), 2.0)
	_head.shade(
		func(x: int, y: int) -> float: return (_noise.surface(x * 0.5, y * 0.6) - 0.5) * 0.13
	)
	# Wet skin: hard glints where the light falls.
	relief.glow(Vector2(37, 34), Vector2(4.5, 1.0), 0.3)
	relief.glow(Vector2(33, 37), Vector2(1.6, 1.0), 0.25)
	relief.glow(Vector2(30, 59), Vector2(3.5, 0.9), 0.2)
	_head.paint(_canvas, _skin_at)
	for s: int in [-1, 1]:
		_canvas.hline(47 + s * 5, 47 + s * 6, 56, _hide[1])
		_canvas.dot(47 + s * 4, 55, _hide[1])


## Dark on top with the marks of the person, pale from the mouth down.
func _skin_at(x: int, y: int) -> PackedColorArray:
	var t: float = absf(_head.across(x, y))
	if y > MOUTH_Y + 1.0 - 1.0 + t * t * 3.0 + _noise.line(x * 0.25) * 2.0:
		return _belly
	match _trait("marks"):
		0:
			return _dark if _noise.surface(x * 0.22, y * 0.24) > 0.66 else _hide
		1:
			return _dark if y < 52 and absf(sin((x - 47) * 0.23)) > 0.86 else _hide
	return _dark if y < 40 + _noise.line(x * 0.3 + 20.0) * 5.0 - t * 4.0 else _hide


## A small round eye on its bulge, with a level pupil.
func _draw_eye(s: int) -> void:
	var tones: PackedColorArray = PortraitTones.cloth(EYES[_trait("eye")])
	var at := Vector2i(47 + s * 18, EYE_Y)
	for dy: int in range(-3, 4):
		for dx: int in range(-4, 5):
			var from: float = Vector2(dx, dy * 1.25).length()
			if from > 4.3:
				continue
			var colour: Color = _dark[1] if from > 3.4 else tones[5 if dy > 0 else 4]
			if absi(dy) <= (1 if absi(dx) < 2 else 0) and absi(dx) <= 2:
				colour = Color8(16, 14, 20)
			_canvas.dot(at.x + dx, at.y + dy, colour)
	# A heavy lid comes down over the top third.
	for dy: int in range(-4, -1):
		var half: int = 5 if dy > -4 else 3
		_canvas.hline(
			at.x - half, at.x + half, at.y + dy, _hide[[6, 5, 3][dy + 4] - (0 if s < 0 else 1)]
		)
	_canvas.hline(at.x - 4, at.x + 4, at.y - 1, _dark[0])
	_canvas.dot(at.x - 1, at.y, Color8(240, 246, 240))


## The mouth runs almost from cheek to cheek and sets firmly down at the ends.
func _draw_mouth() -> void:
	for dx: int in range(-24, 25):
		var t: float = absf(dx) / 24.0
		var y: int = MOUTH_Y + roundi(5.0 * pow(t, 5.0) - 1.5 * sin(t * PI))
		_canvas.dot(47 + dx, y, _hide[0 if t < 0.85 else 1])
		if t < 0.8:
			_canvas.blend(47 + dx, y + 1, Color.BLACK, 0.28)
			_canvas.blend(47 + dx, y + 2, Color.WHITE, 0.16 if dx < 6 else 0.05)
	if _canvas.trait_of("role") == "boatman":
		return
	# Whiskers, for those who are old enough.
	for s: int in [-1, 1]:
		for k: int in 13:
			var at := Vector2(47 + s * (15 + k * 0.55 + sin(k * 0.5)), MOUTH_Y - 2 + k)
			_canvas.dot(int(at.x), int(at.y), _hide[4 if s < 0 else 3])
			_canvas.blend(int(at.x) + 1, int(at.y), Color.BLACK, 0.3)


func _draw_goods() -> void:
	var strings: int = {"boatman": 1, "trader": 2, "matriarch": 3}.get(_canvas.trait_of("role"), 2)
	for k: int in strings:
		var colours: Array[String] = []
		colours.assign(_STRINGS[(k + _trait("coat")) % _STRINGS.size()])
		var ends := Rect2(24 - k * 5, 77 + k * 0.5, 46 + k * 10, 0)
		AlienGarb.beads(_canvas, ends, 7.0 + k * 5.0, colours)
	if _canvas.trait_of("role") != "matriarch":
		return
	# A band of coins across the brow.
	var gold: PackedColorArray = PortraitTones.cloth(GOLD)
	for x: int in range(26, 69, 5):
		var y: int = 36 - roundi(4.0 * (1.0 - pow((x - 47) / 21.0, 2.0)))
		if not _head.has(x + 3, y) or not _head.has(x - 3, y):
			continue
		AlienGarb.bead(_canvas, Vector2i(x, y + 1), gold)
		_canvas.dot(x, y, gold[3])
		_canvas.hline(x - 2, x + 3, y - 1, gold[2])
