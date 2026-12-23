class_name PortraitOutfitKit
extends RefCounted
## The garment pieces the uniforms are built from: necklines, collars, tie, lapels, zipper,
## pockets, epaulettes, patches and straps. Each is a shape painted with the torso's own light
## (PortraitCanvas.cloth()), with a small shadow on what lies under it, so it sits on the body
## instead of floating over it.
## Bible: docs/content/portraits.md ("Uniform variant by field")

const CX: int = PortraitCanvas.CX
const S: int = PortraitCanvas.SIZE
const NECK_Y: int = PortraitTorso.NECK_Y


## A piece through [param points] in [param colour], with its shadow.
static func piece(canvas: PortraitCanvas, points: Array[Vector2i], colour: String) -> void:
	var mask: PortraitMask = PortraitMask.poly(points)
	canvas.cloth(mask, PortraitTones.cloth(colour))
	canvas.drop_shadow(mask)


## A skin V neckline [param depth] deep, with the shadow of its edge.
static func vneck(canvas: PortraitCanvas, depth: int = 14) -> void:
	for y: int in range(NECK_Y - 1, mini(S, NECK_Y + depth)):
		var half: int = roundi(9.0 * (1.0 - (y - NECK_Y) / float(depth)))
		for x: int in range(CX - half, CX + half + 1):
			var value: float = 0.62 - (x - CX) * 0.015
			value -= 0.2 if x <= CX - half + 1 else 0.0
			value -= 0.1 if x == CX and y > NECK_Y + 2 else 0.0
			canvas.dot(x, y, canvas.skin[PortraitTones.step_of(value)])


## A shirt front of [param colour] showing in a V [param depth] deep and [param w] half-wide.
static func shirt_v(canvas: PortraitCanvas, colour: String, depth: int = 26, w: int = 11) -> void:
	var points: Array[Vector2i] = [
		Vector2i(CX - w, NECK_Y - 1), Vector2i(CX, NECK_Y + depth), Vector2i(CX + w, NECK_Y - 1)
	]
	canvas.cloth(PortraitMask.poly(points), PortraitTones.cloth(colour, 0.6), -0.04)


## The two leaves of a shirt collar round a closed neck.
static func shirt_collar(canvas: PortraitCanvas, colour: String) -> void:
	for s: int in [-1, 1]:
		piece(
			canvas,
			[
				Vector2i(CX + s * 10, NECK_Y - 5),
				Vector2i(CX + s, NECK_Y + 2),
				Vector2i(CX + s * 6, NECK_Y + 8),
				Vector2i(CX + s * 13, NECK_Y + 1),
			],
			colour
		)


## A tie from row [param top] down, with its knot.
static func tie(canvas: PortraitCanvas, colour: String, top: int = NECK_Y + 2) -> void:
	piece(
		canvas,
		[
			Vector2i(CX - 2, top + 5),
			Vector2i(CX + 2, top + 5),
			Vector2i(CX + 4, S),
			Vector2i(CX - 4, S)
		],
		colour
	)
	piece(
		canvas,
		[
			Vector2i(CX - 3, top),
			Vector2i(CX + 3, top),
			Vector2i(CX + 2, top + 5),
			Vector2i(CX - 2, top + 5)
		],
		colour
	)


## Jacket lapels.
static func lapels(canvas: PortraitCanvas, colour: String) -> void:
	for s: int in [-1, 1]:
		piece(
			canvas,
			[
				Vector2i(CX + s * 10, NECK_Y - 4),
				Vector2i(CX + s * 5, NECK_Y + 8),
				Vector2i(CX + s * 2, S),
				Vector2i(CX + s * 12, S),
				Vector2i(CX + s * 17, NECK_Y + 13),
				Vector2i(CX + s * 14, NECK_Y + 11),
				Vector2i(CX + s * 16, NECK_Y + 7),
				Vector2i(CX + s * 14, NECK_Y),
			],
			colour
		)


## A folded field collar, open at the throat.
static func stand_collar(canvas: PortraitCanvas, colour: String) -> void:
	vneck(canvas, 8)
	for s: int in [-1, 1]:
		piece(
			canvas,
			[
				Vector2i(CX + s * 11, NECK_Y - 5),
				Vector2i(CX + s * 2, NECK_Y + 6),
				Vector2i(CX + s * 8, NECK_Y + 10),
				Vector2i(CX + s * 15, NECK_Y + 2),
			],
			colour
		)


## A rolled neck (turtleneck) covering the throat.
static func roll_neck(canvas: PortraitCanvas, colour: String) -> void:
	var tones: PackedColorArray = PortraitTones.cloth(colour)
	for y: int in range(NECK_Y - 5, NECK_Y + 4):
		var half: int = 11 + (y - NECK_Y + 5) / 4 - (1 if canvas.female else 0)
		for x: int in range(CX - half, CX + half + 1):
			var value: float = 0.62 - (x - CX) * 0.026 + (0.07 if x % 3 == 0 else 0.0)
			value -= 0.2 if y == NECK_Y + 3 else 0.0
			value += 0.1 if y == NECK_Y - 5 else 0.0
			canvas.dot(x, y, tones[PortraitTones.step_of(value)])


## A centre zipper from row [param top].
static func zipper(canvas: PortraitCanvas, top: int = NECK_Y + 7) -> void:
	for y: int in range(top, S):
		canvas.blend(CX, y, Color.BLACK, 0.55)
		canvas.blend(CX + 1, y, Color8(190, 190, 190), 0.35 if y % 2 == 0 else 0.1)


## Two chest pockets with flaps.
static func pockets(canvas: PortraitCanvas, colour: String) -> void:
	for s: int in [-1, 1]:
		var x: int = CX + s * 20
		piece(
			canvas,
			[Vector2i(x - 6, 89), Vector2i(x + 6, 89), Vector2i(x + 6, 92), Vector2i(x - 6, 92)],
			colour
		)
		for y: int in range(93, S):
			canvas.blend(x - 6, y, Color.BLACK, 0.3)
			canvas.blend(x + 6, y, Color.BLACK, 0.3)
		canvas.blend(x, 91, Color.BLACK, 0.5)


## Shoulder boards, with three pips of [param pip] when given.
static func epaulettes(canvas: PortraitCanvas, colour: String, pip: String = "") -> void:
	for s: int in [-1, 1]:
		piece(
			canvas,
			[
				Vector2i(CX + s * 19, 75),
				Vector2i(CX + s * 33, 79),
				Vector2i(CX + s * 32, 83),
				Vector2i(CX + s * 18, 79),
			],
			colour
		)
		if pip.is_empty():
			continue
		for k: int in 3:
			var x: int = CX + s * (22 + k * 4)
			canvas.dot(x, 78 + k, PortraitTones.cloth(pip)[6])
			canvas.dot(x + 1, 78 + k, PortraitTones.cloth(pip)[4])


## A square patch at ([param x], [param y]); without them, on the sleeve on the lit side.
static func patch(canvas: PortraitCanvas, colour: String, x: int = -1, y: int = 87) -> void:
	var at: int = x if x >= 0 else CX - canvas.shoulder + 4
	var mask: PortraitMask = PortraitMask.rect(at, y, at + 7, y + 7)
	canvas.cloth(mask, PortraitTones.cloth(colour))
	canvas.drop_shadow(mask)
	canvas.hline(at + 2, at + 5, y + 3, PortraitTones.cloth(colour)[7])


## A name badge on the chest with two printed lines.
static func badge(canvas: PortraitCanvas, colour: String, line: Color) -> void:
	var mask: PortraitMask = PortraitMask.rect(CX + 15, 88, CX + 25, 94)
	canvas.cloth(mask, PortraitTones.cloth(colour, 0.6), 0.1)
	canvas.drop_shadow(mask)
	canvas.hline(CX + 17, CX + 18, 91, line)
	canvas.hline(CX + 20, CX + 23, 90, line)
	canvas.hline(CX + 20, CX + 22, 92, line)


## Two vertical straps (overalls, webbing).
static func straps(canvas: PortraitCanvas, colour: String) -> void:
	for s: int in [-1, 1]:
		piece(
			canvas,
			[
				Vector2i(CX + s * 14, NECK_Y + 2),
				Vector2i(CX + s * 20, NECK_Y + 4),
				Vector2i(CX + s * 19, S),
				Vector2i(CX + s * 13, S),
			],
			colour
		)


## A round neckline (T-shirt, sweater): the throat down to a shallow U, edged by a ribbed
## band in [param colour].
static func crew_neck(canvas: PortraitCanvas, colour: String) -> void:
	var opening: PortraitMask = PortraitMask.ellipse(CX, NECK_Y - 1, 10, 5)
	var band: PortraitMask = PortraitMask.ellipse(CX, NECK_Y - 1, 13, 8).minus(opening)
	band = band.intersect(PortraitMask.band(NECK_Y - 1, S))
	for y: int in range(NECK_Y - 1, NECK_Y + 5):
		for x: int in range(CX - 10, CX + 11):
			if opening.has(x, y):
				canvas.dot(x, y, canvas.skin[PortraitTones.step_of(0.55 - (x - CX) * 0.02)])
	canvas.cloth(band, PortraitTones.cloth(colour), 0.08)
