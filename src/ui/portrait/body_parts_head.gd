class_name BodyPartsHead
extends RefCounted
## The head of the full-body sprite: neck, head, face (eyes, nose, mouth, facial hair), hair
## style and accessory (glasses, eye patch), in the portrait's skin and hair ramps, from the
## front, back and right side. Small enough that only the shape of each style shows.
## Bible: docs/content/portraits.md ("The appearance record")

const CX: int = BodyPainter.CX
## Head half-width (15 px across).
const RX: int = 7
const EYE_WHITE := Color8(232, 228, 220)
const LIP := Color8(168, 82, 74)
const FRAME := Color8(30, 30, 34)


## The neck, under the collar.
static func draw_neck(c: BodyPainter) -> void:
	var sy: int = BodyParts.shoulder_y(c)
	var x: int = CX + (1 if c.direction == "side" else 0)
	var half: int = 3 if c.female else 4
	c.shaded(BodyPainter.rect(x - half, sy - 6, x + half, sy + 1), c.skin)


## Head, face, hair and accessory.
static func draw(c: BodyPainter) -> void:
	var cy: int = head_y(c)
	var jaw: float = 4.6 if c.female else (6.0 if c.trait_of("jaw") == "broad" else 5.2)
	match c.direction:
		"front":
			_egg(c, Vector2(CX, cy), Vector2(CX, cy + 4), jaw)
			_face_front(c, cy)
		"side":
			_egg(c, Vector2(CX + 1, cy), Vector2(CX + 3, cy + 5), jaw - 0.6)
			_face_side(c, cy)
		_:
			_egg(c, Vector2(CX, cy), Vector2(CX, cy + 3), 5.4)
	_hair(c, cy)
	if c.direction == "side" and c.trait_of("hair") != "long":
		c.fill(BodyPainter.rect(CX - 1, cy, CX, cy + 2), c.skin[PortraitTones.SHADOW + 1])
	_accessory(c, cy)


## Row of the eyes (head centre) this frame.
static func head_y(c: BodyPainter) -> int:
	return 15 + c.up


## The skull round [param skull] tapering to a jaw of radius [param size] at [param chin].
static func _egg(c: BodyPainter, skull: Vector2, chin: Vector2, size: float) -> void:
	var joints: Array[Vector3] = [
		Vector3(skull.x, skull.y - 1, RX + 0.3), Vector3(chin.x, chin.y, size)
	]
	c.shaded(BodyPainter.limb(joints), c.skin)


static func _face_front(c: BodyPainter, cy: int) -> void:
	var brow: Color = c.hair[PortraitTones.OUTLINE].lerp(c.skin[PortraitTones.OUTLINE], 0.4)
	var white: Color = EYE_WHITE.lerp(c.skin[PortraitTones.MID], 0.3)
	for s: int in [-1, 1]:
		c.hline(CX + s * 2, CX + s * 4, cy - 2, brow)
		c.dot(CX + s * 3, cy, BodyPainter.INK)
		c.dot(CX + s * 4, cy, white)
		c.dot(CX + s * 3, cy + 1, c.skin[PortraitTones.SHADOW])
	c.vline(CX + 1, cy + 1, cy + 2, c.skin[PortraitTones.SHADOW])
	c.hline(CX - 1, CX + 1, cy + 3, c.skin[PortraitTones.SHADOW])
	_facial_hair(c, cy, CX - RX, CX + RX)
	_mouth(c, CX - 2, CX + 2, cy + 5)


static func _face_side(c: BodyPainter, cy: int) -> void:
	c.hline(CX + 4, CX + 7, cy - 2, c.hair[PortraitTones.OUTLINE])
	c.dot(CX + 5, cy, BodyPainter.INK)
	c.dot(CX + 6, cy, EYE_WHITE.lerp(c.skin[PortraitTones.MID], 0.3))
	c.vline(CX + 8, cy + 1, cy + 3, c.skin[PortraitTones.MID])
	c.dot(CX + 9, cy + 2, c.skin[PortraitTones.MID])
	c.dot(CX + 9, cy + 3, c.skin[PortraitTones.SHADOW])
	_facial_hair(c, cy, CX + 1, CX + 9)
	_mouth(c, CX + 5, CX + 7, cy + 5)


static func _mouth(c: BodyPainter, x0: int, x1: int, y: int) -> void:
	c.hline(x0, x1, y, c.skin[PortraitTones.OUTLINE])
	if c.female:
		c.hline(x0 + 1, x1 - 1, y + 1, LIP.lerp(c.skin[PortraitTones.MID], 0.35))


## Beard, moustache or stubble on the lower face between [param x0] and [param x1]: the skin
## already painted there takes the hair's colour and keeps its light.
static func _facial_hair(c: BodyPainter, cy: int, x0: int, x1: int) -> void:
	var kind: String = c.trait_of("facial_hair")
	if kind == "moustache":
		c.hline(x1 - 9, x1 - 5 if c.direction == "front" else x1 - 1, cy + 4, c.hair[3])
		return
	if kind != "beard" and kind != "stubble":
		return
	var share: float = 0.85 if kind == "beard" else 0.32
	for y: int in range(cy + 3, cy + 11):
		for x: int in range(x0, x1 + 1):
			var middle: float = (x0 + x1) * 0.5
			if y < cy + 5 - int(absf(x - middle) > 4.0):
				continue
			c.tint(x, y, c.hair[PortraitTones.SHADOW], share)


## The hair style's shape for this direction, shaded with strands (broken up when curly).
static func _hair(c: BodyPainter, cy: int) -> void:
	var style: String = c.trait_of("hair")
	if style == "bald":
		return
	var shape: PackedByteArray
	match c.direction:
		"front":
			shape = _hair_front(style, cy)
		"back":
			shape = _hair_back(style, cy)
		_:
			shape = _hair_side(style, cy)
	c.strand_slant = 4 if style == "curly" else 0
	c.shaded(shape, c.hair, 0.34 if style == "curly" else 0.22)


static func _above(shape: PackedByteArray, row: int) -> PackedByteArray:
	return BodyPainter.minus(shape, BodyPainter.rect(0, row, BodyPainter.W, BodyPainter.H))


## A round shape of hair from ([param x], [param y]) down to a narrower [param nape].
static func _mass(x: float, y: float, size: float, nape: Vector3) -> PackedByteArray:
	var joints: Array[Vector3] = [Vector3(x, y, size), nape]
	return BodyPainter.limb(joints)


## The rounded top of the hair, from the side or back.
static func _crown(x: int, cy: int, short: bool) -> PackedByteArray:
	return _above(BodyPainter.ellipse(x, cy - 1, RX + (0 if short else 1), 9), cy)


## The uneven top of messy hair.
static func _tufts(cy: int) -> PackedByteArray:
	var joints: Array[Vector3] = [
		Vector3(CX - 6, cy - 5, 2.6),
		Vector3(CX - 2, cy - 9, 2.2),
		Vector3(CX + 2, cy - 7, 2.6),
		Vector3(CX + 5, cy - 8, 1.8),
	]
	return BodyPainter.limb(joints)


static func _hair_front(style: String, cy: int) -> PackedByteArray:
	var short: bool = style in ["military", "buzz", "receding"]
	var size: float = RX + (0.6 if short else 1.4)
	var crown: PackedByteArray = _above(
		_mass(CX, cy - 1.5, size, Vector3(CX, cy, size)), cy + (0 if short else 2)
	)
	match style:
		"messy":
			crown = BodyPainter.union(crown, _tufts(cy))
		"curly":
			crown = _above(BodyPainter.ellipse(CX, cy - 3, RX + 3, 9), cy + 4)
		"bun":
			crown = BodyPainter.union(crown, BodyPainter.ellipse(CX + 1, cy - 11, 3, 3))
		"long":
			for s: int in [-1, 1]:
				var x: int = CX + s * (RX + 1)
				crown = BodyPainter.union(crown, BodyPainter.rect(x - 1, cy - 3, x + 1, cy + 14))
	# The hairline arches over the forehead, higher where the hair recedes.
	var rise: int = 2 if style == "receding" else 0
	var arch: PackedByteArray = BodyPainter.ellipse(CX, cy + 4 - rise, RX - 1, 8 + rise / 2)
	if style in ["side", "messy"]:
		arch = BodyPainter.ellipse(CX + 1, cy + 4, RX - 1, 7)
	return BodyPainter.minus(crown, arch)


static func _hair_back(style: String, cy: int) -> PackedByteArray:
	var short: bool = style in ["military", "buzz"]
	var back: PackedByteArray = _mass(
		CX, cy - 1.0, RX + (0.6 if short else 1.2), Vector3(CX, cy + (2 if short else 3), 6.0)
	)
	back = BodyPainter.union(back, _crown(CX, cy, short))
	match style:
		"messy":
			back = BodyPainter.union(back, _tufts(cy))
		"curly":
			back = _above(BodyPainter.ellipse(CX, cy - 2, RX + 3, 10), cy + 6)
		"bun":
			back = BodyPainter.union(back, BodyPainter.ellipse(CX, cy - 9, 4, 4))
		"ponytail":
			back = BodyPainter.union(back, _mass(CX, cy + 2, 3.0, Vector3(CX, cy + 17, 1.4)))
		"long":
			back = BodyPainter.union(back, _mass(CX, cy, 8.4, Vector3(CX, cy + 13, 6.6)))
	return back


static func _hair_side(style: String, cy: int) -> PackedByteArray:
	var short: bool = style in ["military", "buzz"]
	var size: float = RX + (0.6 if short else 1.2)
	var line: int = cy - (6 if style == "receding" else 4)
	var mass: PackedByteArray = _mass(
		CX + 0.5, cy - 1.0, size, Vector3(CX - 2, cy + (2 if short else 4), 5.0)
	)
	mass = BodyPainter.union(mass, _crown(CX, cy, short))
	match style:
		"messy":
			mass = BodyPainter.union(mass, _tufts(cy))
		"curly":
			mass = _above(BodyPainter.ellipse(CX - 1, cy - 2, RX + 3, 10), cy + 6)
	# Clear of the face: the brow and everything in front of the ear.
	mass = BodyPainter.minus(mass, BodyPainter.rect(CX + 4, line, BodyPainter.W, BodyPainter.H))
	mass = BodyPainter.minus(mass, BodyPainter.rect(CX + 2, cy, BodyPainter.W, BodyPainter.H))
	match style:
		"bun":
			mass = BodyPainter.union(mass, BodyPainter.ellipse(CX - 7, cy - 6, 3, 3))
		"ponytail":
			var tail := Vector3(CX - 9, cy + 13, 1.4)
			mass = BodyPainter.union(mass, _mass(CX - 7, cy - 1, 2.6, tail))
		"long":
			mass = BodyPainter.union(
				mass, _mass(CX - 3, cy + 2, 5.0, Vector3(CX - 4, cy + 13, 4.0))
			)
	return mass


static func _accessory(c: BodyPainter, cy: int) -> void:
	match c.trait_of("accessory"):
		"glasses":
			_glasses(c, cy)
		"patch":
			var eye: int = CX + (5 if c.direction == "side" else 3)
			if c.direction != "back":
				c.fill(BodyPainter.rect(eye - 1, cy - 1, eye + 1, cy + 1), BodyPainter.INK)
			var strap_x: int = CX + (6 if c.direction == "side" else RX)
			c.hline(CX - RX, strap_x, cy - 3, BodyPainter.INK)


static func _glasses(c: BodyPainter, cy: int) -> void:
	if c.direction == "back":
		for s: int in [-1, 1]:
			c.dot(CX + s * RX, cy, FRAME)
		return
	var eyes: Array[int] = [CX - 3, CX + 3]
	if c.direction == "side":
		eyes = [CX + 5]
	for x: int in eyes:
		for p: Vector2i in [Vector2i(-2, -1), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]:
			c.dot(x + p.x, cy + p.y, FRAME)
			c.dot(x + p.x, cy + 1, FRAME)
		c.dot(x - 2, cy, FRAME)
		c.dot(x + 2, cy, FRAME)
	if c.direction == "side":
		c.hline(CX, CX + 3, cy - 1, FRAME)
	else:
		c.hline(CX - 1, CX + 1, cy - 1, FRAME)
