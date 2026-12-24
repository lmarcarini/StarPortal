class_name PortraitCanvas
extends RefCounted
## The 96×96 image a portrait is painted on, with the person being painted: the record, the
## head's measures and the colour tones drawn from it. Surfaces are lit forms (PortraitRelief)
## painted in flat bands of colour (PortraitTones). The canvas remembers which pixels belong
## to the figure, and finish() closes the picture with a dark contour toward the light and a
## thin cool edge light on the shadow side.
## Bible: docs/content/portraits.md ("Style")

## Canvas side, in pixels.
const SIZE: int = PortraitMask.SIZE
## Centre column of the body.
const CX: int = 48
const STEPS: int = PortraitTones.STEPS
## Edge light on the shadow side.
const RIM := Color8(96, 128, 160)

static var _background: Image = null

## The pixels.
var image: Image = null
## The appearance record painted.
var record: Dictionary = {}
var female: bool = false
var head: PortraitHead = null
var skin := PackedColorArray()
var hair := PackedColorArray()
var eye := PackedColorArray()
## The light on the torso, filled by PortraitTorso.
var torso: PortraitRelief = null
## Half-width of the shoulders, set with the torso.
var shoulder: int = 40
## Seeded from the record, so the same record gives the same strands and stubble.
var rng := RandomNumberGenerator.new()
## 1 for every pixel of the figure.
var figure := PackedByteArray()


## A canvas with the background painted, ready for [param look] (an AppearanceRules record).
func _init(look: Dictionary) -> void:
	record = look
	female = str(look.get("sex", "")) == "female"
	rng.seed = hash(JSON.stringify(look, "", true))
	head = PortraitHead.new(look, rng)
	skin = PortraitTones.skin(_pick(PortraitRamp.SKINS, look.get("skin", 0)))
	hair = PortraitTones.cloth(PortraitRamp.hair_hex(look))
	eye = PortraitTones.cloth(_pick(PortraitRamp.EYES, look.get("eye_colour", 0)))
	figure.resize(SIZE * SIZE)
	image = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	image.copy_from(background())


## The record's string value for [param key].
func trait_of(key: String) -> String:
	return str(record.get(key, ""))


## Paints the pixel ([param x], [param y]) of the figure when it is on the canvas.
func dot(x: int, y: int, colour: Color) -> void:
	if x >= 0 and y >= 0 and x < SIZE and y < SIZE:
		image.set_pixel(x, y, colour)
		figure[y * SIZE + x] = 1


## Paints row [param y] from [param x0] to [param x1].
func hline(x0: int, x1: int, y: int, colour: Color) -> void:
	for x: int in range(mini(x0, x1), maxi(x0, x1) + 1):
		dot(x, y, colour)


## Mixes the pixel ([param x], [param y]) toward [param colour] by [param share].
func blend(x: int, y: int, colour: Color, share: float) -> void:
	if x >= 0 and y >= 0 and x < SIZE and y < SIZE:
		image.set_pixel(x, y, image.get_pixel(x, y).lerp(colour, share))


## Paints [param mask] in [param tones] as cloth lying on the torso: the torso's own light,
## a lit upper-left edge and a dark lower-right one. [param lift] lightens the whole piece.
func cloth(mask: PortraitMask, tones: PackedColorArray, lift: float = 0.0) -> void:
	for y: int in range(torso.y0, SIZE):
		for half: int in 2:
			var bits: int = mask.rows[y * 2 + half]
			if bits == 0:
				continue
			var below: int = mask.shifted_word(y, 0, 1, half) if y < SIZE - 1 else bits
			var dark: int = bits & ~(mask.shifted_word(y, 1, 0, half) & below)
			var inner: int = mask.shifted_word(y, -1, 0, half) & mask.shifted_word(y, 0, -1, half)
			_cloth_word(Vector2i(y, half), [bits, dark, bits & ~dark & ~inner], tones, lift)


## Paints word [param at].y of row [param at].x: [param sets] holds the pixels, the dark edge
## and the lit edge, as bits.
func _cloth_word(at: Vector2i, sets: Array[int], tones: PackedColorArray, lift: float) -> void:
	var bits: int = sets[0]
	var dark: int = sets[1]
	var lit: int = sets[2]
	var x: int = at.y * PortraitMask.WORD
	var i: int = (at.x - torso.y0) * SIZE
	var row: int = at.x * SIZE
	while bits != 0:
		if bits & 1:
			var value: float = torso.baked[i + x] + lift
			if dark & 1:
				value -= 0.26
			elif lit & 1:
				value += 0.12
			image.set_pixel(x, at.x, tones[clampi(int(value * STEPS), 0, STEPS - 1)])
			figure[row + x] = 1
		bits >>= 1
		dark >>= 1
		lit >>= 1
		x += 1


## Darkens the figure one pixel to the right of and below [param mask]: the shadow a piece
## of cloth throws on what lies under it.
func drop_shadow(mask: PortraitMask, share: float = 0.28) -> void:
	for y: int in range(torso.y0, SIZE):
		for half: int in 2:
			# Free pixels with the piece on their left or above them.
			var near: int = mask.shifted_word(y, -1, 0, half) | mask.shifted_word(y, 0, -1, half)
			near &= PortraitMask.FULL & ~mask.rows[y * 2 + half]
			var x: int = half * PortraitMask.WORD
			while near != 0:
				if near & 1:
					blend(x, y, Color.BLACK, share)
				near >>= 1
				x += 1


## The contour: figure pixels next to the background are darkened, except on the right, where
## they catch a thin cool light.
func finish() -> void:
	for y: int in SIZE:
		var row: PackedByteArray = figure.slice(y * SIZE, (y + 1) * SIZE)
		var x: int = row.find(1)
		while x >= 0:
			var end: int = row.find(0, x)
			end = SIZE if end < 0 else end
			if x > 0:
				blend(x, y, Color.BLACK, 0.45)
			if end < SIZE:
				blend(end - 1, y, RIM, 0.42)
			for k: int in range(x + 1, end - 1):
				if y > 0 and figure[(y - 1) * SIZE + k] == 0:
					blend(k, y, Color.BLACK, 0.35 if k < CX else 0.15)
			x = row.find(1, end) if end < SIZE else -1


## The figure alone, as painted so far, on a transparent ground (before finish() it has no
## contour).
func cut_out() -> Image:
	var data: PackedByteArray = image.get_data()
	var out := PackedByteArray()
	out.resize(SIZE * SIZE * 4)
	for i: int in SIZE * SIZE:
		if figure[i] == 0:
			continue
		out[i * 4] = data[i * 3]
		out[i * 4 + 1] = data[i * 3 + 1]
		out[i * 4 + 2] = data[i * 3 + 2]
		out[i * 4 + 3] = 255
	return Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, out)


## The background every portrait starts from: dark navy, lighter at the top, a soft
## vignette (built once).
static func background() -> Image:
	if _background != null:
		return _background
	var top := Color.html("#1f2a3c")
	var bottom := Color.html("#0e1420")
	_background = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y: int in SIZE:
		var t: float = clampf(y / float(SIZE) * 1.1, 0.0, 1.0)
		for x: int in SIZE:
			var vignette: float = clampf(Vector2(x - 48, y - 40).length() / 70.0, 0.0, 1.0) * 0.35
			var k: float = clampf(t * 0.7 + vignette, 0.0, 1.0)
			_background.set_pixel(x, y, top.lerp(bottom, k))
	return _background


static func _pick(palette: Array[String], index: Variant) -> String:
	var i: int = 0
	if index is int or index is float:
		var number: float = index
		i = int(number)
	return palette[clampi(i, 0, palette.size() - 1)]
