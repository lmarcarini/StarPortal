class_name BodyHair
extends RefCounted
## The hair of the full-body sprite: one shape for each style and direction, shaded with
## strands (broken up when curly). Rows are counted from the eyes, in units.
## Bible: docs/content/portraits.md ("The appearance record")

const CX: int = BodyPainter.CX
const RX: float = BodyPartsHead.RX
const _CLOSE: Array[String] = ["military", "buzz", "receding"]


## Paints the record's hair on the head whose eyes are on unit row [param cy].
static func draw(c: BodyPainter, cy: int) -> void:
	var style: String = c.trait_of("hair")
	if style == "bald":
		return
	var shape: BodyShape
	match c.direction:
		"front":
			shape = _front(style, cy)
		"back":
			shape = _back(style, cy)
		_:
			shape = _side(style, cy)
	c.strand_slant = 5 if style == "curly" else 0
	c.shaded(shape, c.hair, 0.30 if style == "curly" else 0.22)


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


static func _front(style: String, cy: int) -> BodyShape:
	var close: bool = style in _CLOSE
	var size: float = RX + (0.6 if close else 1.3)
	var crown: BodyShape = BodyShape.ellipse(CX, cy - 2.0, size, size)
	crown = crown.above(cy - 0.5 if close else cy + 1.0)
	match style:
		"messy":
			crown.add(_tufts(cy))
		"curly":
			crown = _curls(CX, cy - 2.5, 7.6).above(cy + 3.0)
		"bun":
			crown.add(BodyShape.ellipse(CX + 0.5, cy - 11, 2.8, 2.6))
		"long":
			for s: int in [-1, 1]:
				var x: float = CX + s * (RX + 0.6)
				crown.add(_mass(x, cy - 2, 1.4, Vector3(x + s * 0.4, cy + 13, 1.3)))
	return crown.minus(_forehead(style, cy))


## The face the hair leaves clear: an arch, higher where the hair recedes, with a parting to
## one side for a side cut.
static func _forehead(style: String, cy: int) -> BodyShape:
	match style:
		"receding":
			var arch: BodyShape = BodyShape.ellipse(CX, cy + 1.5, 6.4, 8.6)
			for s: int in [-1, 1]:
				arch.add(BodyShape.ellipse(CX + s * 3.6, cy - 4.5, 2.2, 3.0))
			return arch
		"side", "messy":
			var points := PackedVector2Array(
				[
					Vector2(CX - 5.8, cy + 6.0),
					Vector2(CX - 5.8, cy - 2.0),
					Vector2(CX - 3.6, cy - 5.6),
					Vector2(CX + 2.0, cy - 4.4),
					Vector2(CX + 6.0, cy - 2.8),
					Vector2(CX + 6.8, cy + 6.0),
				]
			)
			return BodyShape.poly(points)
	var arch := PackedVector2Array(
		[
			Vector2(CX - 6.2, cy + 6.0),
			Vector2(CX - 6.2, cy - 2.6),
			Vector2(CX - 4.6, cy - 5.6),
			Vector2(CX + 5.6, cy - 5.6),
			Vector2(CX + 7.2, cy - 2.6),
			Vector2(CX + 7.2, cy + 6.0),
		]
	)
	return BodyShape.poly(arch, 1)


static func _back(style: String, cy: int) -> BodyShape:
	var close: bool = style in _CLOSE
	var size: float = RX + (0.6 if close else 1.2)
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
