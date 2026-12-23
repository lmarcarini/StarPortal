class_name BodyPartsHead
extends RefCounted
## The head of the full-body sprite. From the front it is the portrait's own head, reduced
## (BodyFace). From the back and the right side it is drawn here to the portrait's measures
## (PortraitHead): neck, skull, ears, the profile with its face, facial hair, age lines and
## accessory. The hair is in BodyHair. Lines of the face are drawn pixel by pixel from the row
## of the eyes.
## Bible: docs/content/portraits.md ("The appearance record")

const CX: int = BodyPainter.CX
## Units per portrait pixel.
const SHARE: float = BodyFace.SHARE / BodyPainter.SCALE
const EYE_WHITE := Color8(226, 220, 212)
const LIP := Color8(168, 82, 74)
const FRAME := Color8(34, 34, 40)


## The hair that falls behind the neck and shoulders, seen from the front.
static func draw_behind(c: BodyPainter) -> void:
	if c.direction == "front":
		_stamp(c, true)


## The neck, under the collar, in the shadow of the jaw.
static func draw_neck(c: BodyPainter) -> void:
	var sy: int = BodyParts.shoulder_y(c)
	var half: float = 3.0 if c.female else 3.8
	var lean: float = 1.2 if c.direction == "side" else 0.0
	var joints: Array[Vector3] = [Vector3(CX + lean, sy - 7, half), Vector3(CX, sy, half + 0.4)]
	c.shaded(BodyShape.limb(joints), c.skin)
	if c.direction == "back":
		return
	var low: int = head_y(c) * 2 + 22
	for y: int in range(low - 4, low + 2):
		for x: int in range(BodyPainter.MIDDLE - 10, BodyPainter.MIDDLE + 12):
			c.tint(x, y, c.skin[PortraitTones.SHADOW], 0.75 if y < low else 0.4)


## Head, face, hair and accessory.
static func draw(c: BodyPainter) -> void:
	if c.direction == "front":
		_stamp(c, false)
		return
	var cy: int = head_y(c)
	var head := PortraitHead.new(c.record, RandomNumberGenerator.new())
	c.dome = Vector3(CX, cy - 0.5, 11.5)
	if c.direction == "side":
		c.dome = Vector3(CX + 4.0, cy + 1.5, 15.0)
		c.shaded(_profile(cy, head), c.skin)
		_face_side(c, cy * 2, head)
	else:
		_ears(c, cy, head)
		c.shaded(_skull(cy, head), c.skin)
	BodyHair.draw(c, cy, head)
	c.dome = Vector3.ZERO
	if c.direction == "side" and c.trait_of("hair") != "long":
		_near_ear(c, cy)
	_accessory(c, cy * 2)


## Unit row of the eyes (head centre) this frame.
static func head_y(c: BodyPainter) -> int:
	return 16 + c.up


static func _stamp(c: BodyPainter, behind: bool) -> void:
	var at := Vector2i(BodyPainter.MIDDLE - BodyFace.MIDDLE, head_y(c) * 2 + 1 - BodyFace.EYE)
	c.stamp(BodyFace.picture(c.record, behind), at)


## Unit rows from the eyes to the chin.
static func _chin(head: PortraitHead) -> float:
	return (head.chin - PortraitHead.EYE) * SHARE


## From the back: a round skull set on the neck.
static func _skull(cy: int, head: PortraitHead) -> BodyShape:
	var wide: float = head.half * SHARE - 0.2
	var joints: Array[Vector3] = [
		Vector3(CX, cy - 1.5, wide),
		Vector3(CX, cy + 2.5, wide * 0.84),
		Vector3(CX, cy + 4.6, 3.8),
	]
	return BodyShape.limb(joints)


## From the right side: forehead, brow, nose, lips, chin and the line of the jaw.
static func _profile(cy: int, head: PortraitHead) -> BodyShape:
	var nose: float = (head.nose_y - PortraitHead.EYE) * SHARE
	var mouth: float = (head.mouth_y - PortraitHead.EYE) * SHARE
	var chin: float = _chin(head)
	var brow: float = 7.6 if head.female else 8.2
	var points := PackedVector2Array(
		[
			Vector2(CX + 2.0, cy - 9.0),
			Vector2(CX + 7.2, cy - 6.5),
			Vector2(CX + brow, cy - 2.0),
			Vector2(CX + 7.2, cy + 0.2),
			Vector2(CX + (10.2 if head.female else 10.8), cy + nose - 0.4),
			Vector2(CX + 7.8, cy + nose + 0.3),
			Vector2(CX + 8.8, cy + mouth - 0.4),
			Vector2(CX + 7.6, cy + mouth + 1.0),
			Vector2(CX + (8.0 if head.female else 8.6), cy + chin - 0.6),
			Vector2(CX + 5.5, cy + chin + 0.5),
			Vector2(CX - 0.5, cy + chin - 2.4),
			Vector2(CX - 3.0, cy + 2.0),
		]
	)
	var shape: BodyShape = BodyShape.poly(points, 1)
	shape.add(BodyShape.ellipse(CX - 0.3, cy - 1.8, 7.0, 7.0))
	return shape


static func _ears(c: BodyPainter, cy: int, head: PortraitHead) -> void:
	for s: int in [-1, 1]:
		c.shaded(BodyShape.ellipse(CX + s * head.half * SHARE, cy + 1.0, 0.9, 2.0), c.skin)


## The ear seen whole, from the side: a rim round a darker hollow.
static func _near_ear(c: BodyPainter, cy: int) -> void:
	c.shaded(BodyShape.ellipse(CX - 1.0, cy + 0.8, 1.2, 1.9), c.skin)
	var x: int = BodyShape.pixel(CX - 1)
	c.vline(x, cy * 2 + 1, cy * 2 + 3, c.skin[PortraitTones.SHADOW - 1])
	c.dot(x + 1, cy * 2 + 1, c.skin[PortraitTones.SHADOW])


## The face from the side, the eyes on pixel row [param y].
static func _face_side(c: BodyPainter, y: int, head: PortraitHead) -> void:
	var x: int = BodyShape.pixel(CX)
	_relief_side(c, Vector2i(x, y), head)
	_brow_side(c, x, y - (5 if c.female else 4))
	var white: Color = EYE_WHITE.lerp(c.skin[PortraitTones.MID], 0.25)
	c.hline(x + 9, x + 13, y - 1, c.skin[0])
	c.hline(x + 10, x + 12, y, white.lerp(c.skin[PortraitTones.SHADOW], 0.35))
	c.hline(x + 10, x + 12, y + 1, white)
	c.vline(x + 12, y, y + 1, BodyPainter.INK)
	c.vline(x + 11, y, y + 1, _iris(c))
	c.hline(x + 9, x + 12, y + 2, c.skin[PortraitTones.SHADOW])
	if c.female:
		c.dot(x + 14, y - 2, c.skin[0])
	var nose: int = y + int((head.nose_y - PortraitHead.EYE) * BodyFace.SHARE)
	c.hline(x + 14, x + 15, nose, c.skin[PortraitTones.OUTLINE])
	var mouth: int = y + int((head.mouth_y - PortraitHead.EYE) * BodyFace.SHARE)
	_facial_hair(c, Vector2i(x + 15, y), Vector2i(mouth - y, int(_chin(head) * 2.0)))
	c.hline(x + 12, x + 16, mouth, c.skin[PortraitTones.OUTLINE])
	var lip: float = 0.6 if c.female else 0.25
	for k: int in 3:
		c.tint(x + 14 + k, mouth - 1, c.skin[PortraitTones.SHADOW].lerp(LIP, lip), 0.8)
		c.tint(x + 14 + k, mouth + 1, c.skin[PortraitTones.LIGHT].lerp(LIP, lip), 0.8)


## Socket, cheekbone, hollow cheek, blush, age lines and scar, with the eye at [param at].
static func _relief_side(c: BodyPainter, at: Vector2i, head: PortraitHead) -> void:
	var dark: Color = c.skin[PortraitTones.SHADOW - 1]
	var pale: Color = c.skin[PortraitTones.HIGHLIGHT]
	for k: int in 7:
		c.tint(at.x + 8 + k, at.y - 2, dark, 0.45)
		c.tint(at.x + 8 + k, at.y - 3, dark, 0.30)
		c.tint(at.x + 5 + k, at.y + 4, pale, 0.30)
		c.tint(at.x + 6 + k, at.y + 5, pale, 0.22)
		c.tint(at.x + 6 + k, at.y + 6, LIP, 0.18)
		c.tint(at.x + 4 + k, at.y + 10 - k / 3, dark, 0.28 if head.older else 0.10)
	for k: int in 3:
		c.tint(at.x + 16, at.y + 1 + k, pale, 0.35)
	if head.older:
		c.hline(at.x + 8, at.x + 14, at.y - 9, c.skin[PortraitTones.SHADOW])
		c.hline(at.x + 9, at.x + 13, at.y - 12, c.skin[PortraitTones.SHADOW])
		for k: int in 3:
			c.dot(at.x + 7 - k / 2, at.y - 1 + k * 2, c.skin[PortraitTones.SHADOW])
			c.tint(at.x + 12 - k / 2, at.y + 7 + k, dark, 0.6)
	if c.trait_of("accessory") == "scar":
		for k: int in 7:
			c.dot(at.x + 7 + k / 2, at.y + 4 + k, pale)
			c.tint(at.x + 8 + k / 2, at.y + 4 + k, dark, 0.6)


static func _iris(c: BodyPainter) -> Color:
	var index: int = c.record.get("eye_colour", 0)
	var hex: String = PortraitRamp.EYES[clampi(index, 0, PortraitRamp.EYES.size() - 1)]
	return PortraitTones.cloth(hex)[PortraitTones.MID]


static func _brow_side(c: BodyPainter, x: int, y: int) -> void:
	var colour: Color = c.hair[PortraitTones.OUTLINE + 1].lerp(c.skin[PortraitTones.OUTLINE], 0.4)
	var kind: String = c.trait_of("brows")
	for k: int in 7:
		var rise: int = int(k < 4) if kind == "angled" else int(k in [2, 3, 4])
		c.dot(x + 8 + k, y - rise, colour)
		if kind == "thick" or (not c.female and k > 2):
			c.dot(x + 8 + k, y - rise + 1, colour)


## Beard, moustache or stubble: the skin already painted there takes the hair's colour and
## keeps its light. The beard runs from the ear along the jaw and round the mouth;
## [param rows] are the mouth and the chin, counted down from the eyes, and [param at] is the
## column of the lips and the row of the eyes.
static func _facial_hair(c: BodyPainter, at: Vector2i, rows: Vector2i) -> void:
	var kind: String = c.trait_of("facial_hair")
	if not kind in ["beard", "moustache", "stubble"]:
		return
	var share: float = 0.35 if kind == "stubble" else 0.88
	for k: int in range(-16, 5):
		var jaw: int = rows.y + 1 - maxi(0, -k - 8) * 2 / 3
		for dy: int in range(2, jaw + 1):
			var under_nose: bool = k > -6 and dy >= rows.x - 2 and dy < rows.x
			var edge: float = rows.x + 2.0 - maxf(0.0, -k - 5.0) * 0.8
			if under_nose or (kind != "moustache" and dy >= edge):
				var tone: int = PortraitTones.SHADOW + int((k + 20 + dy * 2) % 5 == 0)
				c.tint(at.x + k, at.y + dy, c.hair[tone], share)


## The accessory from the side or back, the eyes on pixel row [param y].
static func _accessory(c: BodyPainter, y: int) -> void:
	var x: int = BodyPainter.MIDDLE
	var side: bool = c.direction == "side"
	match c.trait_of("accessory"):
		"glasses" when side:
			for row: int in [y - 2, y + 3]:
				c.hline(x + 8, x + 14, row, FRAME)
			for column: int in [x + 8, x + 14]:
				c.vline(column, y - 2, y + 3, FRAME)
			c.hline(x - 2, x + 7, y - 1, FRAME)
		"glasses":
			for s: int in [-1, 1]:
				c.hline(BodyPainter.column(s, 14), BodyPainter.column(s, 16), y, FRAME)
		"patch":
			if side:
				var eye := Vector2(CX + 5.5, y * 0.5 + 0.2)
				c.shaded(BodyShape.ellipse(eye.x, eye.y, 1.7, 1.7), PortraitTones.cloth("#3a3438"))
			for k: int in range(-14, 15):
				c.dot(x + k, y - 4 + (k / 7 if side else -k / 7), BodyPainter.INK)
