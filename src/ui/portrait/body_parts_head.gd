class_name BodyPartsHead
extends RefCounted
## The head of the full-body sprite: neck, skull, ears and face (eyes, nose, mouth, facial
## hair) and the accessory (glasses, eye patch), in the portrait's skin, eye and hair colours,
## from the front, back and right side. The hair is in BodyHair. The head is 30 pixels across:
## the lines of the face are drawn pixel by pixel from the row of the eyes.
## Bible: docs/content/portraits.md ("The appearance record")

const CX: int = BodyPainter.CX
## Head half-width in units (30 px across).
const RX: float = 7.0
const EYE_WHITE := Color8(226, 220, 212)
const LIP := Color8(168, 82, 74)
const FRAME := Color8(30, 30, 34)


## The neck, under the collar.
static func draw_neck(c: BodyPainter) -> void:
	var sy: int = BodyParts.shoulder_y(c)
	var half: float = 3.0 if c.female else 3.8
	var lean: float = 1.2 if c.direction == "side" else 0.0
	var joints: Array[Vector3] = [Vector3(CX + lean, sy - 7, half), Vector3(CX, sy, half + 0.4)]
	c.shaded(BodyShape.limb(joints), c.skin)


## Head, face, hair and accessory.
static func draw(c: BodyPainter) -> void:
	var cy: int = head_y(c)
	var jaw: float = {"broad": 4.2, "angular": 3.6}.get(c.trait_of("jaw"), 3.0)
	jaw -= 0.7 if c.female else 0.0
	match c.direction:
		"side":
			c.shaded(_profile(cy), c.skin)
			_face_side(c, cy)
		"back":
			_ears(c, cy)
			c.shaded(_skull(cy, jaw), c.skin)
		_:
			_ears(c, cy)
			c.shaded(_skull(cy, jaw), c.skin)
			_face_front(c, cy)
	BodyHair.draw(c, cy)
	if c.direction == "side" and c.trait_of("hair") != "long":
		_near_ear(c, cy)
	_accessory(c, cy)


## Unit row of the eyes (head centre) this frame.
static func head_y(c: BodyPainter) -> int:
	return 16 + c.up


## From the front: a round skull, cheeks that draw in, and a chin [param jaw] units round.
static func _skull(cy: int, jaw: float) -> BodyShape:
	var joints: Array[Vector3] = [
		Vector3(CX, cy - 1.5, RX + 0.2),
		Vector3(CX, cy + 2.5, 5.6 + (jaw - 3.0) * 0.6),
		Vector3(CX, cy + 8.6 - jaw, jaw),
	]
	return BodyShape.limb(joints)


## From the right side: forehead, brow, nose, lips, chin and the line of the jaw.
static func _profile(cy: int) -> BodyShape:
	var points := PackedVector2Array(
		[
			Vector2(CX + 2.0, cy - 9.0),
			Vector2(CX + 7.2, cy - 6.5),
			Vector2(CX + 8.0, cy - 2.0),
			Vector2(CX + 7.2, cy + 0.2),
			Vector2(CX + 10.6, cy + 3.8),
			Vector2(CX + 7.8, cy + 4.4),
			Vector2(CX + 8.7, cy + 6.0),
			Vector2(CX + 7.6, cy + 7.2),
			Vector2(CX + 8.4, cy + 9.6),
			Vector2(CX + 5.5, cy + 10.4),
			Vector2(CX - 0.5, cy + 7.6),
			Vector2(CX - 3.0, cy + 2.0),
		]
	)
	var head: BodyShape = BodyShape.poly(points, 1)
	head.add(BodyShape.ellipse(CX - 0.3, cy - 1.8, 7.0, 7.0))
	return head


static func _ears(c: BodyPainter, cy: int) -> void:
	for s: int in [-1, 1]:
		c.shaded(BodyShape.ellipse(CX + s * 7.0, cy + 1.0, 0.9, 2.0), c.skin)


## The ear seen whole, from the side: a rim round a darker hollow.
static func _near_ear(c: BodyPainter, cy: int) -> void:
	c.shaded(BodyShape.ellipse(CX - 1.0, cy + 0.8, 1.2, 1.9), c.skin)
	var x: int = BodyShape.pixel(CX - 1)
	c.vline(x, cy * 2 + 1, cy * 2 + 3, c.skin[PortraitTones.SHADOW - 1])
	c.dot(x + 1, cy * 2 + 1, c.skin[PortraitTones.SHADOW])


static func _brow_colour(c: BodyPainter) -> Color:
	return c.hair[PortraitTones.OUTLINE + 1].lerp(c.skin[PortraitTones.OUTLINE], 0.4)


static func _face_front(c: BodyPainter, cy: int) -> void:
	var y: int = cy * 2
	for s: int in [-1, 1]:
		_eye(c, s, y)
		_brow(c, s, y - (5 if c.female else 4))
		for k: int in 4:
			c.tint(BodyPainter.column(s, 6 + k), y + 6, LIP, 0.18 if k in [0, 3] else 0.26)
			c.tint(BodyPainter.column(s, 6 + k), y + 7, LIP, 0.18)
	# The nose: a lit ridge, its shaded side, the tip and the nostrils.
	var x: int = BodyPainter.MIDDLE
	var wide: int = 3 if c.trait_of("nose") == "wide" else 2
	c.vline(x - 1, y + 1, y + 5, c.skin[PortraitTones.LIGHT])
	c.vline(x + 1, y + 1, y + 6, c.skin[PortraitTones.SHADOW + 1])
	c.hline(x - wide, x + wide - 1, y + 6, c.skin[PortraitTones.LIGHT])
	c.hline(x - wide, x + wide - 1, y + 7, c.skin[PortraitTones.SHADOW])
	c.dot(x - wide, y + 7, c.skin[PortraitTones.OUTLINE + 1])
	c.dot(x + wide - 1, y + 7, c.skin[PortraitTones.OUTLINE + 1])
	_facial_hair(c, cy)
	_mouth(c, x, y + 11)


## One eye: the upper lid, two rows of white with the iris and pupil, the lower lid.
static func _eye(c: BodyPainter, s: int, y: int) -> void:
	var white: Color = EYE_WHITE.lerp(c.skin[PortraitTones.MID], 0.25)
	var near: int = BodyPainter.column(s, 4)
	var far: int = BodyPainter.column(s, 8)
	c.hline(BodyPainter.column(s, 3), far, y - 2, c.skin[PortraitTones.SHADOW])
	c.hline(near, far, y - 1, c.skin[0])
	c.hline(near, far, y, white.lerp(c.skin[PortraitTones.SHADOW], 0.35))
	c.hline(near, far, y + 1, white)
	c.hline(near, far, y + 2, c.skin[PortraitTones.SHADOW])
	var middle: int = BodyPainter.column(s, 6)
	c.vline(middle, y, y + 1, BodyPainter.INK)
	c.vline(middle + 1, y, y + 1, _iris(c))
	if c.female:
		c.dot(BodyPainter.column(s, 9), y - 1, c.skin[0])


static func _iris(c: BodyPainter) -> Color:
	var index: int = c.record.get("eye_colour", 0)
	var hex: String = PortraitRamp.EYES[clampi(index, 0, PortraitRamp.EYES.size() - 1)]
	return PortraitTones.cloth(hex)[PortraitTones.MID]


static func _brow(c: BodyPainter, s: int, y: int) -> void:
	var kind: String = c.trait_of("brows")
	for k: int in 7:
		var rise: int = 0
		if kind == "angled":
			rise = clampi(k / 3, 0, 1)
		elif k in [2, 3, 4]:
			rise = 1
		var x: int = BodyPainter.column(s, 3 + k)
		c.dot(x, y - rise, _brow_colour(c))
		if kind == "thick" or (not c.female and k < 4):
			c.dot(x, y - rise + 1, _brow_colour(c))


static func _mouth(c: BodyPainter, x: int, y: int) -> void:
	var half: int = {"thin": 3, "wide": 5}.get(c.trait_of("mouth"), 4)
	var lip: float = 0.6 if c.female else 0.22
	for k: int in range(-half + 1, half - 1):
		c.tint(x + k, y - 1, c.skin[PortraitTones.SHADOW].lerp(LIP, lip), 0.8)
		c.tint(x + k, y + 1, c.skin[PortraitTones.LIGHT].lerp(LIP, lip), 0.8)
	c.hline(x - half, x + half - 1, y, c.skin[PortraitTones.OUTLINE])
	c.hline(x - 2, x + 1, y + 3, c.skin[PortraitTones.SHADOW])


static func _face_side(c: BodyPainter, cy: int) -> void:
	var y: int = cy * 2
	var x: int = BodyShape.pixel(CX)
	c.hline(x + 9, x + 14, y - 4, _brow_colour(c))
	c.hline(x + 9, x + 12, y - 3, _brow_colour(c))
	c.hline(x + 9, x + 13, y - 1, c.skin[0])
	c.hline(x + 10, x + 12, y, EYE_WHITE.lerp(c.skin[PortraitTones.MID], 0.3))
	c.hline(x + 10, x + 12, y + 1, EYE_WHITE.lerp(c.skin[PortraitTones.MID], 0.2))
	c.vline(x + 12, y, y + 1, BodyPainter.INK)
	c.dot(x + 11, y + 1, _iris(c))
	c.hline(x + 9, x + 12, y + 2, c.skin[PortraitTones.SHADOW])
	c.hline(x + 14, x + 15, y + 7, c.skin[PortraitTones.OUTLINE + 1])
	for k: int in 4:
		c.tint(x + 7 + k, y + 6, LIP, 0.22)
	_facial_hair(c, cy)
	c.hline(x + 12, x + 16, y + 12, c.skin[PortraitTones.OUTLINE])
	if c.female:
		c.hline(x + 14, x + 16, y + 11, LIP.lerp(c.skin[PortraitTones.MID], 0.35))
		c.hline(x + 14, x + 16, y + 13, LIP.lerp(c.skin[PortraitTones.MID], 0.35))


## Beard, moustache or stubble: the skin already painted there takes the hair's colour and
## keeps its light. The beard runs from the ears along the jaw and round the mouth.
static func _facial_hair(c: BodyPainter, cy: int) -> void:
	var kind: String = c.trait_of("facial_hair")
	if not kind in ["beard", "moustache", "stubble"]:
		return
	var side: bool = c.direction == "side"
	var middle: int = BodyShape.pixel(CX) + (15 if side else 1)
	var share: float = 0.35 if kind == "stubble" else 0.88
	for dy: int in range(2, 21):
		for k: int in range(-16, 17):
			var out: float = absf(k + (0.0 if side else 0.5))
			var under_nose: bool = out < 5.5 and dy >= 9 and dy <= 11
			var edge: float = 13.0 - maxf(0.0, out - 5.0) * (0.7 if side else 1.1)
			if under_nose or (kind != "moustache" and dy >= edge):
				var tone: int = PortraitTones.SHADOW + int((k + dy * 2) % 5 == 0)
				c.tint(middle + k, cy * 2 + dy, c.hair[tone], share)


static func _accessory(c: BodyPainter, cy: int) -> void:
	match c.trait_of("accessory"):
		"glasses":
			_glasses(c, cy * 2)
		"patch":
			_patch(c, cy)


static func _patch(c: BodyPainter, cy: int) -> void:
	var y: int = cy * 2
	if c.direction != "back":
		var x: float = CX + (5.5 if c.direction == "side" else 2.8)
		c.shaded(BodyShape.ellipse(x, cy + 0.2, 1.7, 1.7), PortraitTones.cloth("#1a1a20"))
	for k: int in range(-14, 15):
		c.dot(BodyPainter.MIDDLE + k, y - 4 + k / 7, BodyPainter.INK)


static func _glasses(c: BodyPainter, y: int) -> void:
	var x: int = BodyPainter.MIDDLE
	match c.direction:
		"back":
			for s: int in [-1, 1]:
				c.hline(BodyPainter.column(s, 14), BodyPainter.column(s, 16), y, FRAME)
		"side":
			_lens(c, x + 8, x + 14, y)
			c.hline(x - 2, x + 7, y - 1, FRAME)
		_:
			for s: int in [-1, 1]:
				_lens(c, BodyPainter.column(s, 3), BodyPainter.column(s, 10), y)
				c.hline(BodyPainter.column(s, 11), BodyPainter.column(s, 14), y - 1, FRAME)
			c.hline(x - 2, x + 1, y - 1, FRAME)


## A lens frame between columns [param a] and [param b] round the eye row [param y].
static func _lens(c: BodyPainter, a: int, b: int, y: int) -> void:
	c.hline(a, b, y - 2, FRAME)
	c.hline(a, b, y + 3, FRAME)
	c.vline(a, y - 2, y + 3, FRAME)
	c.vline(b, y - 2, y + 3, FRAME)
