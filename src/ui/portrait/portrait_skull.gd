class_name PortraitSkull
extends RefCounted
## The head of a portrait as a lit form: an egg-shaped base with the brow, eye sockets, nose,
## cheekbones, muzzle, lips and chin raised or sunk in it (PortraitRelief), painted in the
## skin's tones with a little red in the cheeks, nose and ears. Sex and age change the form:
## men have a heavier brow and jaw, women softer ones and fuller lips; older faces have deeper
## folds and hollower cheeks. The lines of the eyes and mouth are in PortraitPartsFace.
## Bible: docs/content/portraits.md ("The appearance record")

const EYE: int = PortraitHead.EYE
## How far the head stands out, in pixels.
const DEPTH: float = 15.0
const BLUSH := Color8(190, 70, 60)


## Paints the ears and the head.
static func draw(canvas: PortraitCanvas) -> void:
	_draw_ears(canvas)
	var head: PortraitHead = canvas.head
	var relief := PortraitRelief.new(Rect2i(24, 12, 48, 57))
	_base(relief, head)
	_brow_and_eyes(relief, head)
	_nose(relief, head, canvas.trait_of("nose"))
	_cheeks(relief, head, canvas.trait_of("jaw"))
	_mouth_and_chin(relief, head, canvas.trait_of("mouth"))
	_paint(canvas, relief)


static func _paint(canvas: PortraitCanvas, relief: PortraitRelief) -> void:
	var head: PortraitHead = canvas.head
	var pink: float = 0.2 if canvas.female else 0.12
	for y: int in range(PortraitHead.TOP, head.chin + 1):
		for x: int in range(head.left[y], head.right[y] + 1):
			var value: float = relief.light(x, y)
			if canvas.female:
				value = lerpf(value, 0.66, 0.24)
			var colour: Color = canvas.skin[PortraitTones.step_of(value)]
			if y > EYE and _blushes(head, x, y):
				colour = colour.lerp(BLUSH, pink)
			canvas.dot(x, y, colour)


## True on the cheeks and the tip of the nose.
static func _blushes(head: PortraitHead, x: int, y: int) -> bool:
	var dx: float = absf(x - head.fx)
	var cheek: float = pow((dx - head.half * 0.58) / 5.0, 2.0) + pow((y - EYE - 9) / 3.2, 2.0)
	var nose: float = pow(dx / 3.0, 2.0) + pow((y - head.nose_y + 2) / 2.0, 2.0)
	return cheek < 1.0 or nose < 1.0


static func _draw_ears(canvas: PortraitCanvas) -> void:
	var head: PortraitHead = canvas.head
	# The far ear shows only its rim; the near one is seen whole.
	for ear: Vector2i in [Vector2i(head.left[EYE + 3], 1), Vector2i(head.right[EYE + 3] + 1, 3)]:
		for y: int in range(EYE - 3, EYE + 9):
			var t: float = (y - EYE - 2.5) / 6.0
			var reach: float = ear.y * sqrt(maxf(0.0, 1.0 - t * t)) + (0.4 if t < 0.2 else -0.5)
			var side: int = -1 if ear.y == 1 else 1
			for k: int in range(-3, ceili(reach)):
				var value: float = 0.62 if side < 0 else (0.48 if k >= 2 else 0.24)
				if side > 0 and absf(t) > 0.72:
					value = 0.42
				var colour: Color = canvas.skin[PortraitTones.step_of(value)]
				canvas.dot(ear.x + side * k, y, colour.lerp(BLUSH, 0.12))


static func _base(relief: PortraitRelief, head: PortraitHead) -> void:
	for row: int in relief.h:
		var y: int = row + relief.y0
		var reach: float = (head.right_at(y) - head.left_at(y)) * 0.5 + 0.6
		var middle: float = (head.right_at(y) + head.left_at(y)) * 0.5 - 1.0
		var up: float = clampf((EYE - 6 - y) / 20.0, 0.0, 1.0)
		var under: float = clampf((y - head.chin + 5) / 6.0, 0.0, 1.0)
		var fall: float = up * up * up * 9.0 + under * under * 5.0
		for col: int in relief.w:
			var t: float = absf(col + relief.x0 - middle) / maxf(reach + 1.0, 1.0)
			if t < 1.0:
				relief.height[row * relief.w + col] = DEPTH * sqrt(1.0 - t * t * sqrt(t)) - fall
			else:
				relief.height[row * relief.w + col] = -fall


static func _brow_and_eyes(relief: PortraitRelief, head: PortraitHead) -> void:
	var brow: float = 0.5 if head.female else 1.5
	for s: int in [-1, 1]:
		var x: float = head.fx + s * head.eye_dx
		relief.bump(Vector2(x - s, EYE - 5), Vector2(5.0, 1.8), brow)
		relief.bump(Vector2(x - s * 1.5, EYE - 1), Vector2(4.2, 2.6), -1.7 if head.female else -2.4)
		relief.bump(Vector2(x, EYE + 0.5), Vector2(3.2, 2.0), 1.3)
		relief.glow(
			Vector2(x - s * 1.5, EYE - 1.5), Vector2(3.8, 2.0), -0.05 if head.female else -0.13
		)
		if head.older:
			relief.glow(Vector2(x, EYE + 4), Vector2(3.0, 1.0), -0.12)
	relief.bump(Vector2(head.fx, EYE - 12), Vector2(9.0, 5.0), 1.2)


static func _nose(relief: PortraitRelief, head: PortraitHead, kind: String) -> void:
	var wide: float = (1.35 if kind == "wide" else 1.0) * (0.85 if head.female else 1.0)
	var tall: float = 0.6 if head.female else 1.0
	var steps: int = head.nose_y - EYE
	for k: int in range(-1, steps):
		var t: float = maxf(0.0, k / float(steps))
		var at := Vector2(head.fx - 0.6 * t, EYE + k)
		relief.bump(at, Vector2(lerpf(1.3, 2.1, t) * wide, 0.8), lerpf(0.5, 1.7, t) * tall)
	var tip := Vector2(head.fx - 0.8, head.nose_y - 2)
	relief.bump(tip, Vector2(2.2 * wide, 2.0), 1.1 * tall)
	for s: int in [-1, 1]:
		relief.bump(
			Vector2(head.fx + s * 3.4 * wide, head.nose_y - 1),
			Vector2(1.2, 1.3),
			0.4 if head.female else 0.7
		)
	relief.glow(tip + Vector2(3.6 * wide, 1.5), Vector2(1.4, 2.2), -0.07)
	relief.glow(Vector2(head.fx, head.nose_y + 0.2), Vector2(2.4 * wide, 0.7), -0.06)


static func _cheeks(relief: PortraitRelief, head: PortraitHead, jaw: String) -> void:
	var bone: float = 1.4 if jaw == "angular" else 0.9
	for s: int in [-1, 1]:
		relief.bump(Vector2(head.fx + s * head.half * 0.62, EYE + 7), Vector2(4.5, 2.8), bone)
		var hollow: float = 0.9 if head.older else (0.7 if jaw == "angular" else 0.25)
		relief.bump(Vector2(head.fx + s * head.half * 0.66, EYE + 14), Vector2(3.6, 3.4), -hollow)
		if head.young:
			continue
		# The fold from the nostril to the corner of the mouth.
		var depth: float = 0.15 if head.older else 0.07
		for k: int in 5:
			var at := Vector2(head.fx + s * (4.5 + k * 0.7), head.nose_y + k)
			relief.glow(at, Vector2(0.8, 0.9), -depth)


static func _mouth_and_chin(relief: PortraitRelief, head: PortraitHead, kind: String) -> void:
	var y: float = head.mouth_y
	var full: float = {"thin": 0.5, "wide": 1.1, "neutral": 0.9}.get(kind, 0.9)
	full *= 1.35 if head.female else 1.0
	relief.bump(Vector2(head.fx, y - 1), Vector2(7.0, 4.5), 1.3)
	# The nose's own slope would leave the whole upper lip in shade.
	for s: int in [-1, 1]:
		relief.glow(Vector2(head.fx + s * 4.0, head.nose_y + 1.5), Vector2(1.8, 1.3), 0.17)
	relief.glow(Vector2(head.fx, y - 2.5), Vector2(3.0, 0.9), 0.20)
	relief.bump(Vector2(head.fx, y + 1.6), Vector2(3.4, 1.1), full)
	relief.glow(Vector2(head.fx, y + 3.6), Vector2(2.6, 0.8), -0.13)
	relief.bump(Vector2(head.fx, head.chin - 3), Vector2(4.2, 2.4), 0.8 if head.female else 1.4)
