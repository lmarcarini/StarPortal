class_name BodyLimbs
extends RefCounted
## The arms, hands, legs and boots of the full-body sprite while standing, walking and working
## (the seated ones are in BodyPartsSeated). Each limb is a chain of round, tapering joints
## (BodyShape.limb()), so shoulders, elbows, knees and wrists read as such: a wide shoulder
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
		c.shaded(BodyShape.limb(joints), tones)
		_trouser_folds(c, Vector2(CX + 1.0 + step * 0.7 + lift, middle), ankle, tones)
		boot(c, Vector2i(foot, BodyPainter.FLOOR - lift), 6)
		return
	var s: int = c.screen_side(limb)
	var thigh: float = c.hip * 0.52
	var foot_x: int = CX + s * (c.leg + 3)
	var joints: Array[Vector3] = [
		Vector3(CX + s * (c.hip - thigh), top + 4, thigh),
		Vector3(CX + s * (c.leg + 3.3), middle, 4.5),
		Vector3(foot_x, ankle, 3.4),
	]
	c.light = -0.05 if s > 0 else 0.0
	c.shaded(BodyShape.limb(joints), tones)
	_trouser_folds(c, Vector2(CX + s * (c.leg + 3.3), middle), ankle, tones)
	c.light = 0.0
	boot(c, Vector2i(foot_x, BodyPainter.FLOOR - lift), 0)


## Creases at the knee ([param knee], units) and where the trousers gather above the boot.
static func _trouser_folds(
	c: BodyPainter, knee: Vector2, ankle: int, tones: PackedColorArray
) -> void:
	var dark: Color = tones[PortraitTones.OUTLINE]
	var x: int = BodyShape.pixel(knee.x)
	var y: int = BodyShape.pixel(knee.y)
	for k: int in 6:
		c.tint(x - 4 + k, y - 2 + k / 3, dark, 0.35)
		c.tint(x - 1 + k, y + 5 - k / 3, dark, 0.28)
	var low: int = BodyShape.pixel(ankle) - 5
	for k: int in 5:
		c.tint(x - 3 + k, low + k / 2, dark, 0.35)


## A boot whose sole is centred on [param at] (units); [param toe] units of toe to the right
## (side view), or 0 for a boot seen from the front.
static func boot(c: BodyPainter, at: Vector2i, toe: int) -> void:
	var tones: PackedColorArray = PortraitTones.cloth(BOOT)
	var shaft: BodyShape = BodyShape.rect(at.x - 3, at.y - 10, at.x + 3, at.y - 3)
	var foot: BodyShape
	if toe > 0:
		var joints: Array[Vector3] = [
			Vector3(at.x - 0.5, at.y - 3.0, 2.7), Vector3(at.x + toe - 2.5, at.y - 2.0, 1.7)
		]
		foot = BodyShape.limb(joints)
		foot.add(BodyShape.rect(at.x - 3, at.y - 2, at.x + toe - 1, at.y))
	else:
		foot = BodyShape.ellipse(at.x, at.y - 3, 3.8, 3.2)
		foot.add(BodyShape.rect(at.x - 4, at.y - 2, at.x + 4, at.y))
	c.shaded(shaft.union(foot), tones)
	# The sole, the top of the shaft and the laces.
	var row: int = BodyShape.pixel(at.y)
	var x0: int = BodyShape.pixel(at.x - (3 if toe > 0 else 4))
	var x1: int = BodyShape.pixel(at.x + (toe - 1 if toe > 0 else 4)) + 1
	c.hline(x0, x1, row, tones[PortraitTones.OUTLINE])
	c.hline(x0, x1, row + 1, tones[0])
	c.hline(BodyShape.pixel(at.x - 3), BodyShape.pixel(at.x + 3) + 1, row - 19, tones[1])
	var lace: int = BodyShape.pixel(at.x + (1.5 if toe > 0 else 0.0))
	for k: int in 3:
		c.hline(lace - 1, lace + 2, row - 14 + k * 3, tones[PortraitTones.HIGHLIGHT])


## One arm and hand of [param limb] in the frame's arm style, sleeve in [param tones].
static func arm(c: BodyPainter, limb: String, tones: PackedColorArray) -> void:
	if c.direction != "side" and c.screen_side(limb) > 0:
		c.light = -0.05
	var joints: Array[Vector3] = sleeve(c, limb)
	_hand(c, joints[joints.size() - 1], _reach(c, limb))
	if c.direction == "side" and limb == "r":
		c.shaded(BodyShape.limb(joints), tones)
	else:
		c.shaded_joined(BodyShape.limb(joints), tones)
	_elbow_folds(c, joints, tones)
	c.light = 0.0


## The joints of the sleeve of [param limb] in the frame's arm style: shoulder, elbow, wrist.
static func sleeve(c: BodyPainter, limb: String) -> Array[Vector3]:
	match str(c.pose.get("arms", "hang")):
		"hang":
			return _hanging(c, limb)
		"forward":
			return _forward(c, limb)
	return BodyPartsSeated.sleeve(c, limb)


## From the wrist to the fingertips, in units.
static func _reach(c: BodyPainter, limb: String) -> Vector2:
	var s: int = c.screen_side(limb)
	match str(c.pose.get("arms", "hang")):
		"hang":
			return Vector2(0.0, 5.0)
		"forward":
			return Vector2(4.5 if c.direction == "side" else -s * 4.0, -0.5)
	return Vector2(4.0, 1.5) if c.direction == "side" else Vector2(-s * 2.5, 3.0)


## The shoulder joint of [param limb]: set into the torso's top corner.
static func shoulder(c: BodyPainter, limb: String) -> Vector3:
	var y: float = BodyParts.shoulder_y(c) + 5.3
	if c.direction == "side":
		return Vector3(CX - 1, y, 4.4)
	return Vector3(CX + c.screen_side(limb) * (c.shoulder - 2.6), y, 3.9)


## A hand at [param wrist], [param reach] long: the palm, closed fingers and a thumb on the
## side of the body.
static func _hand(c: BodyPainter, wrist: Vector3, reach: Vector2) -> void:
	var from := Vector2(wrist.x, wrist.y)
	var side: float = -1.0 if c.direction != "side" and wrist.x > CX else 1.0
	var across: Vector2 = reach.normalized().orthogonal() * side * signf(reach.y - 0.1)
	var palm: Vector2 = from + reach * 0.45
	var tips: Vector2 = from + reach * 1.12
	var hand: Array[Vector3] = [Vector3(palm.x, palm.y, 2.0), Vector3(tips.x, tips.y, 1.3)]
	var base: Vector2 = palm + across * 1.3
	var end: Vector2 = from + reach * 0.95 + across * 2.0
	var thumb: Array[Vector3] = [Vector3(base.x, base.y, 0.7), Vector3(end.x, end.y, 0.45)]
	c.shaded(BodyShape.limb(hand).union(BodyShape.limb(thumb)), c.skin)


## Two short creases on the inside of the elbow.
static func _elbow_folds(c: BodyPainter, joints: Array[Vector3], tones: PackedColorArray) -> void:
	var elbow: Vector3 = joints[1]
	var x: int = BodyShape.pixel(elbow.x)
	var y: int = BodyShape.pixel(elbow.y)
	for k: int in 4:
		c.tint(x - 1 + k, y - 3 - k / 2, tones[PortraitTones.OUTLINE], 0.4)
		c.tint(x + k, y + 1 - k / 2, tones[PortraitTones.OUTLINE], 0.3)


static func _hanging(c: BodyPainter, limb: String) -> Array[Vector3]:
	var sy: int = BodyParts.shoulder_y(c)
	var swing: int = c.value("swing_" + limb)
	var wrist: int = BodyParts.crotch_y(c) - 4
	var joints: Array[Vector3] = [shoulder(c, limb)]
	if c.direction == "side":
		joints.append(Vector3(CX - 2 + swing * 0.35, sy + 20, 3.4))
		joints.append(Vector3(CX + 1 + swing, wrist - absi(swing) * 0.5, 2.6))
	else:
		var s: int = c.screen_side(limb)
		joints.append(Vector3(CX + s * (c.shoulder + 0.5), sy + 19, 3.2))
		joints.append(Vector3(CX + s * (c.shoulder + 0.5), wrist - swing * 0.5, 2.5))
	return joints


## Bent forward at chest height, the hand moved by the frame's "hand_" value. From the back
## the elbows show beside the body and the forearms reach in front of it.
static func _forward(c: BodyPainter, limb: String) -> Array[Vector3]:
	var sy: int = BodyParts.shoulder_y(c)
	var dy: int = c.value("hand_" + limb)
	var joints: Array[Vector3] = [shoulder(c, limb)]
	if c.direction == "side":
		var far: int = 0 if limb == "l" else 2
		joints.append(Vector3(CX, sy + 20, 3.4))
		joints.append(Vector3(CX + 12 + far, sy + 17 + dy, 2.8))
		return joints
	var s: int = c.screen_side(limb)
	var back: bool = c.direction == "back"
	joints.append(Vector3(CX + s * (c.shoulder + (3 if back else 1)), sy + 20, 3.4))
	joints.append(Vector3(CX + s * (c.shoulder - 4 if back else 9), sy + 18 + dy, 2.8))
	return joints
