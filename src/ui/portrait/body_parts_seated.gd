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
static func leg(c: BodyPainter, limb: String, shades: PackedColorArray) -> void:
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


## One seated arm of [param limb] in [param tones] (the sleeve), "lap" or "knees".
static func arm(c: BodyPainter, limb: String, tones: PackedColorArray) -> void:
	var sy: int = BodyParts.shoulder_y(c)
	var on_knees: bool = c.pose.get("arms") == "knees"
	var joints: Array[Vector3] = [BodyLimbs.shoulder(c, limb)]
	if c.direction == "side":
		joints.append(Vector3(CX + (7 if on_knees else -1), sy + 20, 3.7))
		joints.append(
			Vector3(CX + 14, FLOOR_KNEE - 1, 2.8) if on_knees else Vector3(CX + 8, sy + 23, 2.8)
		)
		BodyLimbs.sleeve_and_hand(c, joints, Vector2(4.0, 1.5), tones)
		return
	var s: int = c.screen_side(limb)
	joints.append(Vector3(CX + s * (c.shoulder + 1), sy + 19, 3.6))
	if c.direction == "back":
		joints.append(Vector3(CX + s * (c.shoulder - 2), sy + 25, 2.8))
	elif on_knees:
		joints.append(Vector3(CX + s * 7, FLOOR_KNEE - 2, 2.8))
	else:
		joints.append(Vector3(CX + s * (c.hip - 1), BodyParts.crotch_y(c) - 4, 2.8))
	BodyLimbs.sleeve_and_hand(c, joints, Vector2(-s * 2.5, 3.0), tones)


## From the front on a chair: the thigh comes toward the viewer (a short block), the shin
## goes down to the boot.
static func _chair_front(c: BodyPainter, limb: String, shades: PackedColorArray) -> void:
	var s: int = c.screen_side(limb)
	var top: int = BodyParts.waist_y(c)
	var knee: int = BodyParts.crotch_y(c) + 4
	var x: int = CX + s * (c.leg + 4)
	var shin: Array[Vector3] = [Vector3(x, knee, 4.6), Vector3(x, BodyLimbs.ANKLE, 3.5)]
	c.shaded(BodyPainter.limb(shin), shades)
	BodyLimbs.boot(c, Vector2i(x, BodyPainter.BASELINE), 0)
	var thigh: Array[Vector3] = [Vector3(CX + s * (c.hip - 6), top + 3, 6.0), Vector3(x, knee, 5.6)]
	c.shaded(BodyPainter.limb(thigh), shades)


## From the side on a chair (facing right): the thigh level to the knee, the shin down.
static func _chair_side(c: BodyPainter, shades: PackedColorArray) -> void:
	var crotch: int = BodyParts.crotch_y(c)
	var knee := Vector2i(CX + 15, crotch - 2)
	var joints: Array[Vector3] = [
		Vector3(CX, crotch - 7, c.depth - 0.5),
		Vector3(knee.x, knee.y, 4.8),
		Vector3(knee.x - 1, BodyLimbs.ANKLE, 3.4),
	]
	c.shaded(BodyPainter.limb(joints), shades)
	BodyLimbs.boot(c, Vector2i(knee.x - 1, BodyPainter.BASELINE), 6)


## From the front on the floor: half the hips under the belt, the shin standing up from the
## boot to a rounded knee.
static func _floor_front(c: BodyPainter, limb: String, shades: PackedColorArray) -> void:
	var s: int = c.screen_side(limb)
	var hips: PackedByteArray = BodyPainter.rect(
		mini(CX, CX + s * (c.hip - 1)),
		BodyParts.waist_y(c) + 1,
		maxi(CX, CX + s * (c.hip - 1)),
		BodyPainter.BASELINE - 2
	)
	c.shaded(hips, shades)
	var x: int = CX + s * (c.leg + 4)
	var shin: Array[Vector3] = [Vector3(x, FLOOR_KNEE + 4, 4.8), Vector3(x, BodyLimbs.ANKLE, 3.6)]
	c.shaded(BodyPainter.limb(shin), shades)
	BodyLimbs.boot(c, Vector2i(x, BodyPainter.BASELINE), 0)


## From the side on the floor (facing right): the thigh rises from the hip to the knee, the
## shin comes down to the boot.
static func _floor_side(c: BodyPainter, shades: PackedColorArray) -> void:
	var knee := Vector2i(CX + 13, FLOOR_KNEE + 4)
	var thigh: Array[Vector3] = [
		Vector3(CX - 1, BodyPainter.BASELINE - 7, c.depth - 1.5), Vector3(knee.x, knee.y, 4.8)
	]
	c.shaded(BodyPainter.limb(thigh), shades)
	var shin: Array[Vector3] = [
		Vector3(knee.x, knee.y, 4.6), Vector3(knee.x + 2, BodyLimbs.ANKLE, 3.4)
	]
	c.shaded(BodyPainter.limb(shin), shades)
	BodyLimbs.boot(c, Vector2i(knee.x + 2, BodyPainter.BASELINE), 6)


## From the back: the hips on the seat (or the floor), and on a chair the shins below.
static func _back(c: BodyPainter, limb: String, shades: PackedColorArray, floor_legs: bool) -> void:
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
	c.shaded(BodyPainter.rect(x - c.leg, bottom + 1, x + c.leg, BodyLimbs.ANKLE), shades)
	BodyLimbs.boot(c, Vector2i(x, BodyPainter.BASELINE), 0)
