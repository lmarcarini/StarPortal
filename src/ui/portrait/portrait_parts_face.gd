class_name PortraitPartsFace
extends RefCounted
## The lines of the face, painted by hand rules over the lit head (PortraitSkull): eyes with
## lids, whites, iris and glint, brows, nostrils, lips, age lines, facial hair and the
## accessory (glasses, eye patch, scar). Shapes follow the record's "eyes", "brows", "nose",
## "mouth", "facial_hair", "age" and "accessory".
## Bible: docs/content/portraits.md ("The appearance record")

const EYE: int = PortraitHead.EYE
const LIP: String = "#a8524a"
const PUPIL := Color8(18, 16, 20)
const GLINT := Color8(232, 236, 240)
const FRAME := Color8(34, 34, 40)
const STRAP := Color8(26, 26, 32)


## Paints the features over the head.
static func draw(canvas: PortraitCanvas) -> void:
	for s: int in [-1, 1]:
		_draw_eye(canvas, s)
		_draw_brow(canvas, s)
	_draw_nostrils(canvas)
	if canvas.head.older:
		_draw_age(canvas)
	PortraitFacialHair.draw(canvas)
	_draw_mouth(canvas)


## Paints the record's accessory over the face.
static func draw_accessory(canvas: PortraitCanvas) -> void:
	match canvas.trait_of("accessory"):
		"glasses":
			_draw_glasses(canvas)
		"patch":
			_draw_patch(canvas)
		"scar":
			_draw_scar(canvas)


## One eye, [param s] -1 (the far one, a pixel narrower) or 1. The upper lid is a dark line,
## the iris hangs from it, and the white is tinted by the skin and shaded under the lid.
static func _draw_eye(canvas: PortraitCanvas, s: int) -> void:
	var head: PortraitHead = canvas.head
	var skin: PackedColorArray = canvas.skin
	var kind: String = canvas.trait_of("eyes")
	var ex: int = head.fx + s * head.eye_dx + (1 if s < 0 else 0)
	var inner: int = ex - s * 3
	var outer: int = ex + s * (3 if s > 0 else 2)
	var white: Color = Color8(226, 220, 212).lerp(skin[4], 0.22)
	var big: bool = kind == "round" or (canvas.female and kind == "small")
	var rows: int = 3 if big else (1 if kind == "narrow" and not canvas.female else 2)
	var lid: int = EYE - (1 if big else 0)
	canvas.hline(inner + s, outer, lid - 2, skin[3])
	canvas.hline(inner + s, outer, lid - 1, skin[0])
	canvas.dot(inner, lid, skin[1])
	canvas.dot(outer + s, lid, skin[0] if canvas.female else skin[2])
	for k: int in rows:
		canvas.hline(inner + s, outer, lid + k, white.lerp(skin[2], 0.45 if k == 0 else 0.0))
	if rows == 3:
		canvas.dot(inner + s, lid + 2, skin[4])
	for k: int in rows:
		canvas.dot(ex - 1, lid + k, canvas.eye[3])
		canvas.dot(ex, lid + k, PUPIL if k < 2 else canvas.eye[5])
		canvas.dot(ex + 1, lid + k, canvas.eye[5 if k > 0 else 4])
	if rows > 1:
		canvas.dot(ex - 1, lid, GLINT)
	canvas.hline(inner + s, outer, lid + rows, skin[3])
	if canvas.female:
		canvas.dot(outer + s, lid - 2, skin[0])


static func _draw_brow(canvas: PortraitCanvas, s: int) -> void:
	var head: PortraitHead = canvas.head
	var kind: String = canvas.trait_of("brows")
	var colour: Color = canvas.hair[2].lerp(canvas.skin[1], 0.35)
	var soft: Color = colour.lerp(canvas.skin[4], 0.4)
	var ex: int = head.fx + s * head.eye_dx + (1 if s < 0 else 0)
	var y: int = EYE - (6 if canvas.female else 4)
	for i: int in range(-4, 5):
		# i runs from the nose (-4) to the temple (4).
		if i == 4 and s < 0:
			continue
		var rise: int = 1 if absi(i - 1) <= 1 else 0
		if kind == "angled":
			rise = clampi((i + 4) / (3 if canvas.female else 2), 0, 3) - (1 if i == 4 else 0)
		var row: int = y - rise
		canvas.dot(ex + s * i, row, soft if absi(i) == 4 else colour)
		if kind == "thick" or (not canvas.female and i < 1):
			canvas.dot(ex + s * i, row - 1, colour if kind == "thick" else soft)


static func _draw_nostrils(canvas: PortraitCanvas) -> void:
	var head: PortraitHead = canvas.head
	var reach: int = 3 if canvas.trait_of("nose") == "wide" else 2
	canvas.dot(head.fx - reach, head.nose_y, canvas.skin[1])
	canvas.dot(head.fx + reach - 1, head.nose_y, canvas.skin[1])
	canvas.dot(head.fx + reach, head.nose_y, canvas.skin[2])


## Lips: a dark line between them, the upper lip in shade, the lower one catching the light.
static func _draw_mouth(canvas: PortraitCanvas) -> void:
	var head: PortraitHead = canvas.head
	var kind: String = canvas.trait_of("mouth")
	var skin: PackedColorArray = canvas.skin
	var lip: PackedColorArray = PortraitTones.mixed(
		skin, PortraitTones.skin(LIP), 0.75 if canvas.female else 0.28
	)
	var y: int = head.mouth_y
	var near: int = {"thin": 4, "wide": 6, "neutral": 5}.get(kind, 5)
	var far: int = near - 1
	canvas.hline(head.fx - far + 1, head.fx + near - 1, y, skin[1])
	canvas.dot(head.fx - far, y, skin[2])
	canvas.dot(head.fx + near, y, skin[2])
	canvas.dot(head.fx, y, skin[0])
	canvas.hline(head.fx - far + 2, head.fx + near - 2, y - 1, lip[3])
	canvas.dot(head.fx, y - 1, lip[2])
	if kind == "thin" and not canvas.female:
		canvas.hline(head.fx - far + 2, head.fx + near - 2, y + 1, lip[4])
		return
	canvas.hline(head.fx - far + 1, head.fx + near - 1, y + 1, lip[5 if canvas.female else 4])
	canvas.hline(head.fx - 2, head.fx, y + 1, lip[7 if canvas.female else 5])
	if canvas.female or kind == "wide":
		canvas.hline(head.fx - far + 2, head.fx + near - 2, y + 2, lip[3])


static func _draw_age(canvas: PortraitCanvas) -> void:
	var head: PortraitHead = canvas.head
	var line: Color = canvas.skin[3]
	canvas.hline(head.fx - 7, head.fx + 6, EYE - 11, line)
	canvas.hline(head.fx - 5, head.fx + 8, EYE - 14, line)
	for s: int in [-1, 1]:
		var x: int = head.fx + s * (head.eye_dx + 5)
		canvas.dot(x, EYE + 1, line)
		canvas.dot(x + s, EYE + 2, line)
		canvas.dot(x, EYE - 1, line)
	canvas.dot(head.fx - 1, EYE - 4, line)
	canvas.dot(head.fx + 1, EYE - 5, line)


static func _draw_glasses(canvas: PortraitCanvas) -> void:
	var head: PortraitHead = canvas.head
	for s: int in [-1, 1]:
		var ex: int = head.fx + s * head.eye_dx + (1 if s < 0 else 0)
		var x0: int = ex - (4 if s < 0 else 5)
		var x1: int = ex + 5
		for y: int in range(EYE - 2, EYE + 4):
			for x: int in range(x0 + 1, x1):
				canvas.blend(x, y, GLINT, 0.10)
		canvas.hline(x0 + 1, x1 - 1, EYE - 3, FRAME)
		canvas.hline(x0 + 1, x1 - 1, EYE + 4, FRAME)
		for y: int in range(EYE - 2, EYE + 4):
			canvas.dot(x0, y, FRAME)
			canvas.dot(x1, y, FRAME)
		for k: int in 3:
			canvas.blend(x1 - 1 - k, EYE - 2 + k, GLINT, 0.55)
	canvas.hline(head.fx - 2, head.fx + 2, EYE - 1, FRAME)
	canvas.hline(head.fx + head.eye_dx + 6, head.right[EYE], EYE - 2, FRAME)


static func _draw_patch(canvas: PortraitCanvas) -> void:
	var head: PortraitHead = canvas.head
	var ex: int = head.fx + head.eye_dx
	var leather: PackedColorArray = PortraitTones.cloth("#3a3438")
	for x: int in range(head.left[EYE - 10], head.right[EYE - 4] + 1):
		var y: int = EYE - 4 - (ex - x) / 3 if x < ex else EYE - 4 + (x - ex) / 5
		if head.has(x, y):
			canvas.dot(x, y, STRAP)
			canvas.blend(x, y + 1, Color.BLACK, 0.18)
	for y: int in range(EYE - 4, EYE + 6):
		var reach: int = 5 - maxi(0, y - EYE - 1)
		for x: int in range(ex - reach, ex + reach + 1):
			var value: float = 0.62 - (x - ex) * 0.05 - (y - EYE) * 0.04
			canvas.dot(x, y, leather[PortraitTones.step_of(value)])


static func _draw_scar(canvas: PortraitCanvas) -> void:
	var head: PortraitHead = canvas.head
	for i: int in 9:
		var x: int = head.fx + 7 + i / 2
		var y: int = EYE + 5 + i
		if head.has(x + 1, y):
			canvas.blend(x, y, canvas.skin[7], 0.75)
			canvas.blend(x + 1, y, canvas.skin[2], 0.7)
	for i: int in 3:
		canvas.blend(head.fx + 6 + i / 2, EYE - 7 + i, canvas.skin[7], 0.75)
