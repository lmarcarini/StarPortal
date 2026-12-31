class_name KindredGarb
extends RefCounted
## What the Kindred wear: they are people like us, so the staff's own painter draws them, in
## homespun cloth, a woven shawl with the pattern of their hearth and an amber pin. An elder
## has a wool collar and the hearth mark in ochre on the brow.
## Bible: docs/content/portraits.md ("Other peoples"); docs/bible/art-and-audio.md (earth,
## textile colours, hearth amber)

const CX: int = PortraitCanvas.CX
const NECK_Y: int = PortraitTorso.NECK_Y
const TUNICS: Array[String] = ["#6e5a40", "#59603f", "#7a5240", "#5a5550"]
const SHAWLS: Array[String] = ["#8a3f2c", "#45604a", "#8a6c3a", "#4a5870"]
const THREADS: Array[String] = ["#dccba0", "#d9a441", "#4a2c22", "#d8c8a8"]
const WOOL := "#cfc4ab"
const AMBER := "#e09a2c"


## Paints the clothes on [param torso].
static func draw(canvas: PortraitCanvas, torso: PortraitMask, role: String) -> void:
	var kind: int = _kind(canvas.trait_of("hair"), canvas.trait_of("jaw"))
	canvas.cloth(torso, PortraitTones.cloth(TUNICS[kind]))
	PortraitOutfitKit.vneck(canvas, 9)
	_laces(canvas)
	if role == "carter":
		PortraitOutfitKit.straps(canvas, "#4a3424")
		_kerchief(canvas, SHAWLS[kind])
		return
	_shawl(canvas, torso, kind)
	if role == "elder":
		_wool(canvas)
	_pin(canvas)


## Which of the colours somebody with the appearance record [param record] wears.
static func kind_of(record: Dictionary) -> int:
	return _kind(str(record.get("hair", "")), str(record.get("jaw", "")))


static func _kind(hair: String, jaw: String) -> int:
	return absi(hash(hair + jaw)) % TUNICS.size()


## An elder's hearth mark: strokes of ochre on the cheekbones, painted once the head is drawn.
static func draw_mark(canvas: PortraitCanvas) -> void:
	var ochre := Color8(168, 72, 34)
	for s: int in [-1, 1]:
		for row: int in 3:
			var x: int = canvas.head.fx + s * (canvas.head.eye_dx - 2 + row)
			for k: int in 5 - row:
				canvas.blend(x + s * k, PortraitHead.EYE + 6 + row * 2, ochre, 0.75)


## The tunic's laced opening.
static func _laces(canvas: PortraitCanvas) -> void:
	for k: int in 4:
		canvas.blend(CX - 1 + k % 2, NECK_Y + 9 + k * 3, Color.BLACK, 0.5)
		canvas.hline(CX - 2, CX + 2, NECK_Y + 10 + k * 3, Color.html("#c8b48c"))


## The shawl: one side over the other, striped across in the hearth's own order.
static func _shawl(canvas: PortraitCanvas, torso: PortraitMask, kind: int) -> void:
	var under: PortraitMask = PortraitMask.poly(
		[Vector2i(CX + 8, 66), Vector2i(CX + 48, 78), Vector2i(CX + 48, 97), Vector2i(CX + 2, 97)]
	)
	var over: PortraitMask = (
		PortraitMask
		. poly(
			[
				Vector2i(CX - 10, 66),
				Vector2i(0, 78),
				Vector2i(0, 97),
				Vector2i(CX + 22, 97),
				Vector2i(CX + 12, 88),
			]
		)
	)
	for side: PortraitMask in [under.intersect(torso), over.intersect(torso)]:
		canvas.cloth(side, PortraitTones.cloth(SHAWLS[kind]))
		var lean: float = 0.55 if side.has(4, 94) else -0.55
		for y: int in range(66, 96):
			for x: int in 96:
				if side.has(x, y):
					_weave(canvas, Vector2i(x, y), lean, kind)
		canvas.drop_shadow(side, 0.4)


## One stitch of the pattern: two plain stripes and a row of diamonds between them.
static func _weave(canvas: PortraitCanvas, at: Vector2i, lean: float, kind: int) -> void:
	var down: float = fposmod(at.y + (at.x - CX) * lean * 0.6, 17.0)
	var along: int = posmod(at.x, 6)
	var light: float = canvas.torso.light(at.x, at.y)
	var step: int = PortraitTones.step_of(light)
	var first: PackedColorArray = PortraitTones.cloth(THREADS[kind])
	var second: PackedColorArray = PortraitTones.cloth(THREADS[(kind + 1) % THREADS.size()])
	if int(down) in [2, 10]:
		canvas.dot(at.x, at.y, first[step])
	elif down >= 4.0 and down < 9.0 and absf(down - 6.5) + absf(along - 2.5) < 2.4:
		canvas.dot(at.x, at.y, second[step])


## An elder's collar of raw wool, in small lit tufts.
static func _wool(canvas: PortraitCanvas) -> void:
	var tones: PackedColorArray = PortraitTones.cloth(WOOL)
	for s: int in [-1, 1]:
		for k: int in 44:
			var t: float = k / 43.0
			var at := Vector2(CX + s * (11 + t * 24), 72 + t * t * 7)
			at += Vector2(canvas.rng.randf_range(-1.0, 1.0), canvas.rng.randf_range(-1.5, 4.0))
			for i: int in 21:
				var off := Vector2i(i % 5 - 2, i / 5 - 2)
				if off.length_squared() > 5:
					continue
				var value: float = 0.56 - (off.x + off.y) * 0.1 - (0.1 if s > 0 else 0.0)
				canvas.dot(
					int(at.x) + off.x, int(at.y) + off.y, tones[PortraitTones.step_of(value)]
				)


## The amber pin that closes the shawl.
static func _pin(canvas: PortraitCanvas) -> void:
	var at := Vector2(CX + 9, 86)
	AlienGarb.ring(canvas, at, Vector2(2.2, 4.4), PortraitTones.cloth("#8a6236"))
	var amber: PackedColorArray = PortraitTones.cloth(AMBER)
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			if dx * dx + dy * dy < 6:
				canvas.dot(int(at.x) + dx, int(at.y) + dy, amber[clampi(5 + dx + dy, 3, 7)])
	canvas.dot(int(at.x) - 1, int(at.y) - 1, Color8(255, 236, 190))


## A carter's neck cloth, knotted at the throat.
static func _kerchief(canvas: PortraitCanvas, colour: String) -> void:
	(
		PortraitOutfitKit
		. piece(
			canvas,
			[
				Vector2i(CX - 13, NECK_Y - 4),
				Vector2i(CX + 13, NECK_Y - 4),
				Vector2i(CX + 14, NECK_Y + 2),
				Vector2i(CX + 1, NECK_Y + 13),
				Vector2i(CX - 14, NECK_Y + 2),
			],
			colour
		)
	)
	for k: int in 3:
		canvas.blend(CX - 2 + k, NECK_Y + 3 + k, Color.BLACK, 0.4)
		canvas.blend(CX + 3 - k, NECK_Y + 3 + k * 2, Color.BLACK, 0.3)
