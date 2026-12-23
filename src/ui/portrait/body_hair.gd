class_name BodyHair
extends RefCounted
## The hair of the full-body sprite from the back and the side (from the front it comes with the
## portrait's head, BodyFace): one shape for each style, lit as a dome like the portrait's, with
## strands (broken up when curly) and skin showing through clipped sides. Rows are counted from
## the eyes, in units.
## Bible: docs/content/portraits.md ("The appearance record")

const CX: int = BodyPainter.CX
const RX: float = 7.0
const _CLOSE: Array[String] = ["military", "buzz", "receding"]


## Paints the record's hair on the head whose eyes are on unit row [param cy].
static func draw(c: BodyPainter, cy: int, head: PortraitHead) -> void:
	var style: String = c.trait_of("hair")
	if style == "bald":
		return
	var back: bool = c.direction == "back"
	var wide: float = head.half * BodyPartsHead.SHARE if back else RX
	var shape: BodyShape = _back(style, cy, wide) if back else _side(style, cy)
	c.strand_slant = 5 if style == "curly" else 0
	c.dome = Vector3(CX, cy - 1.0, 13.0 if style == "long" else 10.5)
	c.shaded(shape, c.hair, 0.30 if style == "curly" else 0.20)
	if PortraitHairStyle.of(style, c.female).faded:
		_fade(c, shape, cy * 2, 0.30 if style == "buzz" else 0.0)


## Skin shows through clipped hair: [param base] everywhere, and more toward the ears and nape.
static func _fade(c: BodyPainter, shape: BodyShape, eyes: int, base: float) -> void:
	for y: int in range(shape.top, shape.bottom + 1):
		var share: float = base + clampf((y - eyes + 8) / 22.0, 0.0, 0.55)
		var runs: PackedInt32Array = shape.runs(y)
		for i: int in range(0, runs.size(), 2):
			for x: int in range(runs[i], runs[i + 1] + 1):
				c.tint(x, y, c.skin[PortraitTones.SHADOW], share)


static func _mass(x: float, y: float, size: float, nape: Vector3) -> BodyShape:
	var joints: Array[Vector3] = [Vector3(x, y, size), nape]
	return BodyShape.limb(joints)


## The uneven top of messy hair.
static func _tufts(cy: int) -> BodyShape:
	var joints: Array[Vector3] = [
		Vector3(CX - 6.5, cy - 4, 2.2),
		Vector3(CX - 4, cy - 8, 2.0),
		Vector3(CX - 1, cy - 8.5, 2.2),
		Vector3(CX + 1.5, cy - 9, 1.6),
		Vector3(CX + 5, cy - 7, 2.2),
	]
	return BodyShape.limb(joints)


## Curls round the head: a ring of small balls [param size] units out from ([param x],
## [param y]).
static func _curls(x: float, y: float, size: float) -> BodyShape:
	var shape: BodyShape = BodyShape.ellipse(x, y, size, size)
	for i: int in 11:
		var angle: float = PI * (0.85 + 1.3 * i / 10.0)
		var at := Vector2(x + cos(angle) * size, y + sin(angle) * size)
		shape.add(BodyShape.ellipse(at.x, at.y, 1.6, 1.6))
	return shape


static func _back(style: String, cy: int, wide: float) -> BodyShape:
	var close: bool = style in _CLOSE
	var size: float = wide + (0.6 if close else 1.2)
	var nape := Vector3(CX, cy + (0.5 if close else 2.0), 6.2)
	var back: BodyShape = _mass(CX, cy - 2.0, size, nape).above(cy + (4.0 if close else 6.0))
	# The hairline at the neck is rounded, not cut square.
	var low: float = cy + (4.0 if close else 6.0)
	back.add(_mass(CX - 2.6, low, 0.9, Vector3(CX + 2.6, low, 0.9)))
	match style:
		"messy":
			back.add(_tufts(cy))
		"curly":
			back = _curls(CX, cy - 1.5, 7.8).above(cy + 6.0)
		"bun":
			back.add(BodyShape.ellipse(CX, cy - 8, 3.4, 3.2))
		"ponytail":
			back.add(_mass(CX, cy + 2, 2.6, Vector3(CX + 0.6, cy + 17, 1.1)))
		"long":
			back.add(_mass(CX, cy, 8.2, Vector3(CX, cy + 13, 6.8)).above(cy + 17.0))
	return back


static func _side(style: String, cy: int) -> BodyShape:
	var close: bool = style in _CLOSE
	var size: float = RX + (0.7 if close else 1.4)
	var nape := Vector3(CX - 2.5, cy + (0.0 if close else 1.5), 5.4)
	var mass: BodyShape = _mass(CX - 0.3, cy - 1.8, size, nape).above(cy + (4.0 if close else 6.0))
	match style:
		"messy":
			mass.add(_tufts(cy))
		"curly":
			mass = _curls(CX - 0.8, cy - 2.2, 7.8).above(cy + 6.0)
	mass = mass.minus(_clear_of_face(style, cy))
	match style:
		"bun":
			mass.add(BodyShape.ellipse(CX - 8, cy - 5, 2.8, 2.8))
		"ponytail":
			mass.add(_mass(CX - 7.5, cy - 2, 2.2, Vector3(CX - 9.5, cy + 13, 1.1)))
		"long":
			mass.add(_mass(CX - 3, cy + 1, 4.8, Vector3(CX - 4, cy + 13, 3.8)))
	return mass


## From the side: the face and everything in front of the ear, with a short sideburn.
static func _clear_of_face(style: String, cy: int) -> BodyShape:
	var line: float = cy - (7.0 if style == "receding" else 4.6)
	var points := PackedVector2Array(
		[
			Vector2(CX + 12.0, line),
			Vector2(CX + 5.0 - (3.0 if style == "receding" else 0.0), line),
			Vector2(CX + 2.6, cy - 1.5),
			Vector2(CX + 2.0, cy + 1.5),
			Vector2(CX - 1.5, cy + 2.6),
			Vector2(CX - 2.6, cy + 12.0),
			Vector2(CX + 12.0, cy + 12.0),
		]
	)
	return BodyShape.poly(points)
