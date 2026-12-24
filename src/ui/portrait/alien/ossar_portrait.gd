class_name OssarPortrait
extends RefCounted
## The Ossar, keepers of the Rings: heavy, grey-skinned, with plates of bone grown over brow,
## cheeks and jaw, slits for a nose and small gold eyes deep in shadow. Everything they wear is
## worship of the Ring: a warden carries a bronze one behind the head, an envoy wears a tall
## bronze mitre hung with chains, an acolyte only a hood.
## Bible: docs/content/portraits.md ("Other peoples"); docs/bible/art-and-audio.md (bone,
## bronze, liturgical gold)

const EYE_Y: int = 40
const HIDES: Array[String] = ["#77747c", "#6a6f78", "#85786f", "#5f5b66"]
const EYES: Array[String] = ["#f0c050", "#f2dc8a", "#f09038"]
const ROBES: Array[String] = ["#5c2822", "#3e2a3c", "#5a3a20", "#2e3638"]
const BONE := "#cdbf9f"
const BRONZE := "#8a6236"
const GOLD := "#d9b04a"
const HALO := Vector2(48.5, 36.5)

var _canvas: PortraitCanvas = null
var _noise: AlienNoise = null
var _head: AlienForm = null
var _hide := PackedColorArray()
var _bone := PackedColorArray()
var _bronze := PackedColorArray()
var _gold := PackedColorArray()


func _init(canvas: PortraitCanvas) -> void:
	_canvas = canvas
	_noise = AlienNoise.new(canvas.rng)
	_hide = PortraitTones.cloth(HIDES[_trait("hide")])
	_bone = PortraitTones.cloth(BONE)
	_bronze = PortraitTones.cloth(BRONZE)
	_gold = PortraitTones.cloth(GOLD)
	var wide: float = _trait("width") - 1.0
	var jaw: float = _trait("jaw") - 1.0
	_head = (
		AlienForm
		. new(
			[
				Vector3(12, 40, 55),
				Vector3(17, 32, 62),
				Vector3(27, 28 - wide, 66 + wide),
				Vector3(38, 27 - wide, 67 + wide),
				Vector3(48, 28 - wide, 65.5 + wide),
				Vector3(57, 30 - jaw, 63 + jaw),
				Vector3(64, 34 - jaw, 58 + jaw),
				Vector3(68, 40, 53),
			],
			16.0,
			Vector2(10, 6)
		)
	)


## Paints the whole portrait, back to front.
func draw() -> void:
	var role: String = _canvas.trait_of("role")
	if role == "warden":
		_draw_halo()
	elif role == "acolyte":
		_draw_hood()
	_draw_robe(role)
	_draw_collar(role)
	_draw_head()
	for s: int in [-1, 1]:
		_draw_eye(s)
	_draw_mouth()
	if role == "acolyte":
		_draw_hood_edge()
	elif role == "envoy":
		_draw_mitre()


func _trait(key: String) -> int:
	return int(str(_canvas.record.get(key, 0)))


## A Ring of bronze behind the head, with the nine marks of an address in gold.
func _draw_halo() -> void:
	AlienGarb.ring(_canvas, HALO, Vector2(28.5, 35.0), _bronze)
	AlienGarb.ring(_canvas, HALO, Vector2(27.0, 28.6), _gold)
	for k: int in 9:
		var angle: float = PI * (1.0 + (k + 0.5) / 9.0)
		var at := Vector2i((HALO + Vector2.from_angle(angle) * 31.8).round())
		for dy: int in range(-1, 2):
			_canvas.hline(at.x - 1, at.x + 1, at.y + dy, _bronze[1])
		_canvas.hline(at.x - 1, at.x, at.y - 1, _gold[7])
		_canvas.hline(at.x - 1, at.x, at.y, _gold[5])


func _draw_robe(role: String) -> void:
	var rise: float = 0.0 if role == "acolyte" else 3.0
	var mask: PortraitMask = (
		AlienGarb
		. torso(
			_canvas,
			[
				Vector2(1, 96),
				Vector2(3, 86 - rise),
				Vector2(12, 77 - rise),
				Vector2(28, 71),
				Vector2(48, 68),
				Vector2(68, 71),
				Vector2(84, 77 - rise),
				Vector2(92, 86 - rise),
				Vector2(95, 96),
			],
			18.0
		)
	)
	for k: int in 7:
		var x: float = 12 + k * 12
		AlienGarb.fold(_canvas, Vector2(x + (48 - x) * 0.15, 78), Vector2(x, 97), 0.17)
	_canvas.torso.bake()
	_canvas.cloth(mask, PortraitTones.cloth(ROBES[_trait("robe")]))
	if role != "acolyte":
		for s: int in [-1, 1]:
			_draw_shoulder(s)
	_draw_stole()


## A bronze shoulder guard of four lapping plates, each with a lit rim, studded in gold.
func _draw_shoulder(s: int) -> void:
	var at := Vector2(48 + s * 37, 91)
	var guard: PortraitMask = PortraitMask.ellipse(at.x, at.y, 18, 17)
	_canvas.cloth(guard, _bronze, 0.04)
	_canvas.drop_shadow(guard, 0.45)
	for y: int in range(74, 96):
		# The outermost columns stay plain: a wide window stretches them to its edge.
		for x: int in range(maxi(2, int(at.x) - 18), mini(93, int(at.x) + 18) + 1):
			if not guard.has(x, y):
				continue
			var from: float = Vector2((x - at.x) / 18.0, (y - at.y) / 17.0).length() * 17.0
			match int(fposmod(from, 5.0)):
				0:
					_canvas.blend(x, y, Color.BLACK, 0.5)
				4:
					_canvas.blend(x, y, _bronze[7], 0.45)
	for k: int in 4:
		var angle: float = -PI * (0.2 + k * 0.2)
		var stud: Vector2 = at + Vector2(cos(angle) * 15.0, sin(angle) * 14.0)
		AlienGarb.bead(_canvas, Vector2i(stud.round()), _gold)


## The bone-coloured band down the chest, with the marks of the Ring sewn in gold.
func _draw_stole() -> void:
	for s: int in [-1, 1]:
		var points: Array[Vector2i] = [
			Vector2i(48 + s * 14, 72),
			Vector2i(48 + s * 22, 74),
			Vector2i(48 + s * 14, 96),
			Vector2i(48 + s * 4, 96),
		]
		PortraitOutfitKit.piece(_canvas, points, BONE)
		for k: int in 3:
			var at := Vector2i(48 + s * (16 - k * 3), 78 + k * 7)
			var kind: int = int(_noise.line(k * 3.0 + s * 5.0 + 20.0) * 3.0)
			_canvas.hline(at.x - 1, at.x + 1, at.y + kind, _bronze[3])
			for dy: int in 4:
				_canvas.dot(at.x + kind - 1, at.y + dy, _bronze[2])


## A gorget: rings of bronze from the shoulders to the jaw.
func _draw_collar(role: String) -> void:
	var rings: int = 2 if role == "acolyte" else 4
	for k: int in rings:
		var y0: int = 79 - k * 5
		var half: float = 21.0 - k * 1.6
		for y: int in range(y0 - 5, y0 + 4):
			for x: int in range(ceili(47.5 - half), floori(47.5 + half) + 1):
				var t: float = (x - 47.5) / half
				var row: float = y - 4.0 * sqrt(1.0 - t * t) + 2.0
				if row < y0 - 4.5 or row > y0 + 0.5:
					continue
				var value: float = 0.52 - t * 0.3 - t * t * 0.14
				value += 0.2 if row < y0 - 3.4 else (-0.24 if row > y0 - 0.6 else 0.0)
				_canvas.dot(x, y, _bronze[PortraitTones.step_of(value)])


func _draw_head() -> void:
	var relief: PortraitRelief = _head.relief
	for s: int in [-1, 1]:
		var x: float = 46.5 + s * 9
		relief.bump(Vector2(x, EYE_Y - 6), Vector2(6.5, 2.2), 3.6)
		relief.bump(Vector2(x - s, EYE_Y + 0.5), Vector2(4.5, 3.0), -4.0)
		relief.glow(Vector2(x - s, EYE_Y), Vector2(5.5, 3.2), -0.3)
		relief.bump(Vector2(x + s * 4, EYE_Y + 9), Vector2(4.5, 2.6), 3.0)
		relief.bump(Vector2(x + s * 2, EYE_Y + 17), Vector2(3.4, 4.0), -2.0)
	relief.bump(Vector2(46.5, 53), Vector2(3.0, 5.0), 1.6)
	relief.bump(Vector2(46.5, 64), Vector2(7.0, 2.5), 1.6)
	_raise_crest(relief)
	_head.shade(func(x: int, y: int) -> float: return _skin_light(x, y))
	_head.paint(_canvas, _skin_at)
	# Slits where we would have a nose.
	for s: int in [-1, 1]:
		for k: int in 4:
			_canvas.dot(46 + s * (2 + k / 2) + (1 if s > 0 else 0), 49 + k, _hide[0])


## One keel, two, or a row of knobs along the top of the skull.
func _raise_crest(relief: PortraitRelief) -> void:
	for k: int in 8:
		var y: float = 13 + k * 2.4
		match _trait("crest"):
			0:
				relief.bump(Vector2(46.5, y), Vector2(1.8, 1.8), 1.7)
			1:
				for s: int in [-1, 1]:
					relief.bump(Vector2(46.5 + s * (4.5 + k * 0.4), y), Vector2(1.7, 1.8), 1.5)
			_:
				if k % 2 == 0:
					relief.bump(Vector2(46.5, y + 1.0), Vector2(3.4, 1.4), 2.4)


## Hide is pitted; bone is smooth, with a dark seam round each plate.
func _skin_light(x: int, y: int) -> float:
	var plate: float = _plate(x, y)
	if plate > 0.0:
		return 0.06 if plate > 0.13 else -0.18
	return (_noise.surface(x * 0.55, y * 0.6) - 0.5) * 0.16


## How deep inside a plate of bone ([param x], [param y]) lies; 0 outside them.
func _plate(x: int, y: int) -> float:
	var dx: float = absf(x - 46.5)
	var brow: float = 1.0 - pow(dx / 18.5, 2.0) - pow((y - 23.0 - dx * 0.28) / 11.5, 2.0)
	var cheek: float = 1.0 - pow((dx - 15.5) / 5.5, 2.0) - pow((y - 50.0 - dx * 0.1) / 5.0, 2.0)
	var chin: float = 1.0 - pow(dx / 7.5, 2.0) - pow((y - 66.0) / 4.5, 2.0)
	return maxf(0.0, maxf(brow, maxf(cheek, chin)))


func _skin_at(x: int, y: int) -> PackedColorArray:
	return _bone if _plate(x, y) > 0.0 else _hide


## A small eye that shines in the shadow of the brow.
func _draw_eye(s: int) -> void:
	var tones: PackedColorArray = PortraitTones.cloth(EYES[_trait("eye")])
	var x: int = 46 + s * 8 + (1 if s > 0 else 0)
	_canvas.hline(x - 3, x + 3, EYE_Y - 1, _hide[0])
	_canvas.hline(x - 3, x + 3, EYE_Y, _hide[0])
	_canvas.hline(x - 2, x + 2, EYE_Y + 1, _hide[0])
	_canvas.hline(x - 2, x + 2, EYE_Y, tones[5])
	_canvas.hline(x - 1, x + 1, EYE_Y + 1, tones[3])
	_canvas.dot(x, EYE_Y, tones[7])
	_canvas.dot(x - 1, EYE_Y, tones[7])
	_canvas.blend(x, EYE_Y + 2, tones[5], 0.3)
	_canvas.blend(x - 1, EYE_Y + 2, tones[5], 0.3)


## A wide mouth without lips, closed over the upright seams of the teeth.
func _draw_mouth() -> void:
	for dx: int in range(-9, 10):
		var y: int = 59 + (1 if absi(dx) > 6 else 0)
		_canvas.dot(46 + dx, y, _hide[0])
		_canvas.blend(46 + dx, y + 1, Color.WHITE, 0.12)
		if posmod(dx, 3) == 0:
			for k: int in range(-2, 3):
				_canvas.blend(46 + dx, y + k, Color.BLACK, 0.45)


## The hood behind the head.
func _draw_hood() -> void:
	var hood := (
		AlienForm
		. new(
			[
				Vector3(3, 42, 55),
				Vector3(8, 30, 66),
				Vector3(20, 21, 74),
				Vector3(40, 17, 78),
				Vector3(60, 15, 81),
				Vector3(80, 12, 84),
			],
			14.0,
			Vector2(8, 1)
		)
	)
	var tones: PackedColorArray = PortraitTones.cloth(ROBES[_trait("robe")])
	hood.shade(
		func(x: int, y: int) -> float: return (_noise.line(hood.across(x, y) * 4.0) - 0.5) * 0.2
	)
	hood.paint(_canvas, func(_x: int, _y: int) -> PackedColorArray: return tones)
	for y: int in range(9, 80):
		for x: int in range(20, 76):
			if absf(hood.across(x, y)) < 0.8 and _canvas.figure[y * 96 + x] == 1:
				_canvas.blend(x, y, Color.BLACK, 0.7)


## The hood's edge over the brow, and the shadow it throws on the face.
func _draw_hood_edge() -> void:
	var tones: PackedColorArray = PortraitTones.cloth(ROBES[_trait("robe")])
	for x: int in range(23, 73):
		var t: float = (x - 47.5) / 25.0
		var low: float = 15.0 + 30.0 * pow(absf(t), 3.0)
		for y: int in range(int(low) - 7, int(low) + 5):
			if y > low and _head.has(x, y):
				_canvas.blend(x, y, Color.BLACK, 0.4)
			elif y <= low and _canvas.figure[y * 96 + x] == 1:
				var value: float = 0.6 - t * 0.24 - (0.25 if y > low - 1.0 else 0.0)
				var here: PackedColorArray = _gold if int(low - y) == 2 else tones
				_canvas.dot(x, y, here[PortraitTones.step_of(value)])


## A tall cap of bronze with a gold ring on its front, and chains down both sides of the face.
func _draw_mitre() -> void:
	var cap := (
		AlienForm
		. new(
			[
				Vector3(1, 43, 51),
				Vector3(6, 36, 58),
				Vector3(14, 30, 64),
				Vector3(24, 27, 67),
				Vector3(29, 26, 68),
			],
			14.0,
			Vector2(6, 1)
		)
	)
	cap.shade(
		func(x: int, y: int) -> float:
			var seam: bool = absf(fposmod(cap.across(x, y) * 2.5 + 0.5, 1.0) - 0.5) < 0.05
			return (-0.2 if seam else 0.0) + (0.14 if y == 25 else (-0.2 if y == 24 else 0.0))
	)
	cap.paint(
		_canvas, func(_x: int, y: int) -> PackedColorArray: return _gold if y > 24 else _bronze
	)
	AlienGarb.ring(_canvas, Vector2(46.5, 14.5), Vector2(3.4, 6.2), _gold)
	for x: int in range(27, 68):
		_canvas.blend(x, 30, Color.BLACK, 0.45)
		_canvas.blend(x, 31, Color.BLACK, 0.3)
	for s: int in [-1, 1]:
		for k: int in 3:
			var at := Vector2(47 + s * (20 - k * 3), 30)
			for i: int in 14 - k * 3:
				_canvas.dot(int(at.x), int(at.y) + i * 2, _gold[6 if s < 0 else 4])
				_canvas.dot(int(at.x), int(at.y) + i * 2 + 1, _gold[2])
