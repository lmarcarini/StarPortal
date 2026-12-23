class_name BodyLimbs
extends RefCounted
## The arms, hands, legs and boots of the full-body sprite while standing, walking and working
## (the seated ones are in BodyPartsSeated). Each limb is a chain of round, tapering joints
## (BodyPainter.limb()), so shoulders, elbows, knees and wrists read as such: a wide shoulder
## set into the torso, a slightly bent elbow, a calf that narrows to the boot.
## Bible: docs/content/portraits.md ("Full body")

const CX: int = BodyPainter.CX
const BOOT := "#2e2a26"
## Row of the ankles when the foot is on the floor.
const ANKLE: int = 113


## One leg and boot of [param limb] ("l" or "r") in [param tones] (the trousers).
static func leg(c: BodyPainter, limb: String, tones: PackedColorArray) -> void:
	if c.pose.get("legs", "stand") != "stand":
		BodyPartsSeated.leg(c, limb, tones)
		return
	var lift: int = c.value("lift_" + limb)
	var top: int = BodyParts.waist_y(c)
	var ankle: int = ANKLE - lift
	var middle: float = (top + ankle) * 0.5 + 3.0
	if c.direction == "side":
		var step: int = c.value("step_" + limb)
		var foot: int = CX - 1 + step * 7 / 5
		var joints: Array[Vector3] = [
			Vector3(CX - 0.5, top + 4, c.depth - 1.5),
			Vector3(CX + 1.0 + step * 0.7 + lift, middle, 4.6),
			Vector3(foot, ankle, 3.3),
		]
		c.shaded(BodyPainter.limb(joints), tones)
		boot(c, Vector2i(foot, BodyPainter.BASELINE - lift), 6)
		return
	var s: int = c.screen_side(limb)
	var thigh: float = c.hip * 0.52
	var foot_x: int = CX + s * (c.leg + 3)
	var joints: Array[Vector3] = [
		Vector3(CX + s * (c.hip - thigh), top + 4, thigh),
		Vector3(CX + s * (c.leg + 3.3), middle, 4.5),
		Vector3(foot_x, ankle, 3.4),
	]
	c.shaded(BodyPainter.limb(joints), tones)
	boot(c, Vector2i(foot_x, BodyPainter.BASELINE - lift), 0)


## A boot whose sole is centred on [param at]; [param toe] pixels of toe to the right (side
## view), or 0 for a boot seen from the front.
static func boot(c: BodyPainter, at: Vector2i, toe: int) -> void:
	var shaft: PackedByteArray = BodyPainter.rect(at.x - 3, at.y - 10, at.x + 3, at.y - 4)
	var sole: PackedByteArray = BodyPainter.rect(at.x - 4, at.y - 4, at.x + 4, at.y)
	if toe > 0:
		sole = BodyPainter.union(
			BodyPainter.rect(at.x - 3, at.y - 5, at.x + toe - 2, at.y),
			BodyPainter.rect(at.x - 3, at.y - 3, at.x + toe, at.y)
		)
	c.shaded(BodyPainter.union(shaft, sole), PortraitTones.cloth(BOOT))


## One arm and hand of [param limb] in the frame's arm style, sleeve in [param tones].
static func arm(c: BodyPainter, limb: String, tones: PackedColorArray) -> void:
	match str(c.pose.get("arms", "hang")):
		"hang":
			_hanging(c, limb, tones)
		"forward":
			_forward(c, limb, tones)
		_:
			BodyPartsSeated.arm(c, limb, tones)


## The shoulder joint of [param limb]: set into the torso's top corner.
static func shoulder(c: BodyPainter, limb: String) -> Vector3:
	var y: int = BodyParts.shoulder_y(c) + 5
	if c.direction == "side":
		return Vector3(CX - 1, y, 4.6)
	return Vector3(CX + c.screen_side(limb) * (c.shoulder - 2.5), y, 4.2)


## Paints a sleeve through [param joints] and a hand at its end, [param reach] from the wrist.
static func sleeve_and_hand(
	c: BodyPainter, joints: Array[Vector3], reach: Vector2, tones: PackedColorArray
) -> void:
	var wrist: Vector3 = joints[joints.size() - 1]
	var hand: Array[Vector3] = [
		Vector3(wrist.x + reach.x * 0.4, wrist.y + reach.y * 0.4, 2.2),
		Vector3(wrist.x + reach.x, wrist.y + reach.y, 1.9),
	]
	c.shaded(BodyPainter.limb(hand), c.skin)
	c.shaded(BodyPainter.limb(joints), tones)


static func _hanging(c: BodyPainter, limb: String, tones: PackedColorArray) -> void:
	var sy: int = BodyParts.shoulder_y(c)
	var swing: int = c.value("swing_" + limb)
	var wrist: int = BodyParts.crotch_y(c) - 4
	var joints: Array[Vector3] = [shoulder(c, limb)]
	if c.direction == "side":
		joints.append(Vector3(CX - 2 + swing * 0.35, sy + 20, 3.7))
		joints.append(Vector3(CX + 1 + swing, wrist - absi(swing) * 0.5, 2.9))
	else:
		var s: int = c.screen_side(limb)
		joints.append(Vector3(CX + s * (c.shoulder + 0.5), sy + 20, 3.6))
		joints.append(Vector3(CX + s * (c.shoulder + 0.5), wrist - swing * 0.5, 2.8))
	sleeve_and_hand(c, joints, Vector2(0.0, 5.0), tones)


## Bent forward at chest height, the hand moved by the frame's "hand_" value. From the back
## the elbows show beside the body and the forearms reach in front of it.
static func _forward(c: BodyPainter, limb: String, tones: PackedColorArray) -> void:
	var sy: int = BodyParts.shoulder_y(c)
	var dy: int = c.value("hand_" + limb)
	var joints: Array[Vector3] = [shoulder(c, limb)]
	if c.direction == "side":
		var far: int = 0 if limb == "l" else 2
		joints.append(Vector3(CX, sy + 20, 3.7))
		joints.append(Vector3(CX + 12 + far, sy + 17 + dy, 2.8))
		sleeve_and_hand(c, joints, Vector2(4.5, -0.5), tones)
		return
	var s: int = c.screen_side(limb)
	var back: bool = c.direction == "back"
	joints.append(Vector3(CX + s * (c.shoulder + (3 if back else 1)), sy + 20, 3.7))
	joints.append(Vector3(CX + s * (c.shoulder - 4 if back else 9), sy + 18 + dy, 2.8))
	sleeve_and_hand(c, joints, Vector2(-s * 4.0, -0.5), tones)
