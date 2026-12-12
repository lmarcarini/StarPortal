class_name BodyPartsSeated
extends RefCounted
## The seated limb styles of the full-body sprite (owner request 2026-12-12: people resting and
## sitting at work): legs "chair" (sitting on a chair or bench, thighs level, shins down) and
## "floor" (sitting on the floor, knees drawn up, in front of the body), arms "lap" (hands on
## the thighs) and "knees" (forearms on the knees, hands hanging in front). Seated, the upper
## body sits at a fixed height whatever the person's height (BodyPainter.seat_drop()); the boots
## still stand on BodyPainter.BASELINE.
## Bible: docs/content/portraits.md; art-and-audio ("Characters": work and idle cycles)

const CX: int = BodyPainter.CX
## Rows the upper body sits lower on a chair and on the floor than standing at full height.
const CHAIR_DROP: int = 21
const FLOOR_DROP: int = 46
## Row of the knee tops when sitting on the floor.
const FLOOR_KNEE: int = 97


## True when the legs are drawn over the body: knees drawn up, seen from the front or side.
static func knees_in_front(c: BodyPainter) -> bool:
	return c.pose.get("legs", "stand") == "floor" and c.direction != "back"


## One seated leg and boot of [param limb] in [param shades] (the trouser ramp).
static func leg(c: BodyPainter, limb: String, shades: Array[Color]) -> void:
	var floor_legs: bool = c.pose.get("legs", "stand") == "floor"
	match c.direction:
		"side":
			if floor_legs:
				_floor_side(c, shades)
			else:
				_chair_side(c, shades)
		"back":
			_back(c, limb, shades, floor_legs)
		_:
			if floor_legs:
				_floor_front(c, limb, shades)
			else:
				_chair_front(c, limb, shades)


## One seated arm of [param limb] in [param sleeve] (the sleeve ramp), "lap" or "knees".
static func arm(c: BodyPainter, limb: String, sleeve: Array[Color]) -> void:
	var sy: int = BodyParts.shoulder_y(c)
	var on_knees: bool = c.pose.get("arms") == "knees"
	if c.direction == "side":
		var elbow := Vector2i(CX + (8 if on_knees else -1), sy + (19 if on_knees else 18))
		var hand := Vector2i(CX + 17, FLOOR_KNEE + 1) if on_knees else Vector2i(CX + 11, sy + 21)
		_limb(c, [Vector2i(CX - 3, sy + 1), Vector2i(CX + 3, sy + 1)], elbow, sleeve)
		_limb(c, [elbow + Vector2i(-2, -2), elbow + Vector2i(1, -2)], hand, sleeve)
		BodyParts.paint_hand(c, hand.x, hand.y - 1)
		return
	var s: int = c.screen_side(limb)
	var w: int = c.shoulder
	var elbow := Vector2i(CX + s * (w + 2), sy + 17)
	var shoulder: Array[Vector2i] = [
		Vector2i(CX + s * (w - 2), sy), Vector2i(CX + s * (w + 3), sy + 2)
	]
	_limb(c, shoulder, elbow, sleeve)
	if c.direction == "back":
		return
	var hand := (
		Vector2i(CX + s * 4, FLOOR_KNEE)
		if on_knees
		else Vector2i(CX + s * (c.hip - 2), BodyParts.crotch_y(c) - 1)
	)
	_limb(c, [elbow + Vector2i(-2, -1), elbow + Vector2i(2, -1)], hand, sleeve)
	BodyParts.paint_hand(c, hand.x, hand.y)


## A sleeve from the two top corners [param top] down to a 5 px wide end at [param end].
static func _limb(
	c: BodyPainter, top: Array[Vector2i], end: Vector2i, sleeve: Array[Color]
) -> void:
	var points: Array[Vector2i] = [
		top[0], top[1], Vector2i(end.x + 3, end.y + 2), Vector2i(end.x - 2, end.y + 2)
	]
	c.shaded(BodyPainter.poly(points), sleeve)


static func _boot(c: BodyPainter, x: int, toe: int) -> void:
	var ankle: int = 114
	var floor_y: int = BodyPainter.BASELINE
	var shape: PackedByteArray = BodyPainter.rect(x - 3, ankle, x + 3, floor_y)
	if toe != 0:
		shape = BodyPainter.union(
			shape,
			BodyPainter.rect(mini(x - 3, x + toe), floor_y - 3, maxi(x + 3, x + toe), floor_y)
		)
	c.shaded(shape, PortraitRamp.ramp(BodyParts.BOOT))


## From the front on a chair: the thigh comes toward the viewer (a short block), the shin
## goes down to the boot.
static func _chair_front(c: BodyPainter, limb: String, shades: Array[Color]) -> void:
	var s: int = c.screen_side(limb)
	var top: int = BodyParts.waist_y(c) - 3
	var knee: int = BodyParts.crotch_y(c) + 5
	var x: int = CX + s * (c.leg + 2)
	var thigh: Array[Vector2i] = [
		Vector2i(CX, top),
		Vector2i(CX + s * c.hip, top),
		Vector2i(CX + s * (c.hip + 1), knee),
		Vector2i(CX + s, knee),
	]
	c.shaded(BodyPainter.poly(thigh), shades)
	c.shaded(BodyPainter.rect(x - c.leg, knee, x + c.leg, 114), shades)
	_boot(c, x, 0)


## From the side on a chair (facing right): the thigh level to the knee, the shin down.
static func _chair_side(c: BodyPainter, shades: Array[Color]) -> void:
	var top: int = BodyParts.waist_y(c) - 3
	var crotch: int = BodyParts.crotch_y(c)
	var knee := Vector2i(CX + 15, crotch - 2)
	var thigh: Array[Vector2i] = [
		Vector2i(CX - c.depth + 2, top),
		Vector2i(CX + c.depth - 1, top),
		Vector2i(CX + c.depth, crotch - 6),
		Vector2i(knee.x + 3, knee.y - 3),
		Vector2i(knee.x + 3, knee.y + 4),
		Vector2i(CX - c.depth + 2, crotch + 3),
	]
	c.shaded(BodyPainter.poly(thigh), shades)
	var shin: Array[Vector2i] = [
		Vector2i(knee.x - 3, knee.y + 3),
		Vector2i(knee.x + 3, knee.y + 3),
		Vector2i(knee.x + 2, 115),
		Vector2i(knee.x - 3, 115),
	]
	c.shaded(BodyPainter.poly(shin), shades)
	_boot(c, knee.x, 6)


## From the front on the floor: half the hips under the belt, the shin standing up from the
## boot to a rounded knee.
static func _floor_front(c: BodyPainter, limb: String, shades: Array[Color]) -> void:
	var s: int = c.screen_side(limb)
	var hips: PackedByteArray = BodyPainter.rect(
		mini(CX, CX + s * (c.hip - 1)),
		BodyParts.waist_y(c) + 1,
		maxi(CX, CX + s * (c.hip - 1)),
		BodyPainter.BASELINE - 2
	)
	c.shaded(hips, shades)
	var x: int = CX + s * (c.leg + 4)
	var shin: PackedByteArray = BodyPainter.union(
		BodyPainter.rect(x - c.leg - 1, FLOOR_KNEE + 2, x + c.leg + 1, 114),
		BodyPainter.rect(x - c.leg, FLOOR_KNEE, x + c.leg, FLOOR_KNEE + 2)
	)
	c.shaded(shin, shades)
	_boot(c, x, 0)


## From the side on the floor (facing right): the thigh rises from the hip to the knee, the
## shin comes down to the boot.
static func _floor_side(c: BodyPainter, shades: Array[Color]) -> void:
	var low: int = BodyPainter.BASELINE - 1
	var knee := Vector2i(CX + 12, FLOOR_KNEE)
	var thigh: Array[Vector2i] = [
		Vector2i(CX - c.depth + 1, low),
		Vector2i(CX - c.depth + 1, low - 9),
		Vector2i(knee.x - 3, knee.y),
		Vector2i(knee.x + 3, knee.y),
		Vector2i(knee.x + 4, knee.y + 6),
		Vector2i(CX + 4, low),
	]
	c.shaded(BodyPainter.poly(thigh), shades)
	var shin: Array[Vector2i] = [
		Vector2i(knee.x - 1, knee.y + 2),
		Vector2i(knee.x + 4, knee.y + 2),
		Vector2i(knee.x + 5, 115),
		Vector2i(knee.x, 115),
	]
	c.shaded(BodyPainter.poly(shin), shades)
	_boot(c, knee.x + 2, 6)


## From the back: the hips on the seat (or the floor), and on a chair the shins below.
static func _back(c: BodyPainter, limb: String, shades: Array[Color], floor_legs: bool) -> void:
	var s: int = c.screen_side(limb)
	var bottom: int = BodyPainter.BASELINE if floor_legs else BodyParts.crotch_y(c) + 3
	var hips: PackedByteArray = BodyPainter.rect(
		mini(CX, CX + s * (c.hip + 1)),
		BodyParts.waist_y(c) - 3,
		maxi(CX, CX + s * (c.hip + 1)),
		bottom
	)
	c.shaded(hips, shades)
	if floor_legs:
		return
	var x: int = CX + s * (c.leg + 2)
	c.shaded(BodyPainter.rect(x - c.leg, bottom + 1, x + c.leg, 114), shades)
	_boot(c, x, 0)
