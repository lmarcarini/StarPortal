class_name BodyParts
extends RefCounted
## The body layer of the full-body sprite: the torso and the uniform on it, in the uniform
## colours of the portrait (PortraitPartsOutfit), and the order the whole figure is drawn in.
## The details on it are in BodyUniform, the limbs in BodyLimbs (BodyPartsSeated when seated),
## the head and face in BodyPartsHead and the hair in BodyHair.
## Proportions (owner fix 2026-12-12, the bodies read as a box on sticks): about seven and a
## half heads tall, the waist a third of the way down, legs half the height, a torso that
## narrows from the shoulders to the waist, hips under the belt and arms that reach the top of
## the thighs. Layers, back to front: far limbs, torso, uniform details, head, near limbs
## (knees drawn up go over the body); from the back, working arms show elbows out and the
## forearms go in behind.
## Bible: docs/content/portraits.md ("Uniform variant by field")

const CX: int = BodyPainter.CX
const BELT := "#2a2622"
## Top colour, trouser colour and top saturation of each uniform variant, by field.
const OUTFITS: Dictionary[String, Dictionary] = {
	"military":
	{
		"standard": ["#4b5135", "#4b5135", 1.0],
		"officer": ["#3b4232", "#3b4232", 1.0],
		"expedition": ["#5d5a3e", "#5d5a3e", 1.0],
		"casual": ["#24282c", "#4b5135", 1.0],
		"command": ["#2b3446", "#2b3446", 1.0],
	},
	"science":
	{
		"labcoat": ["#d9d6cc", "#3a3f48", 0.5],
		"shirt_tie": ["#8fa6b8", "#3a3f48", 0.7],
		"overalls": ["#56636b", "#56636b", 1.0],
		"casual": ["#6b5a4a", "#3a3f48", 1.0],
	},
	"engineering":
	{
		"coverall": ["#6d5a3c", "#6d5a3c", 1.0],
		"vest": ["#4a4f55", "#3a3d40", 1.0],
		"jacket": ["#3a3d40", "#3a3d40", 1.0],
		"casual": ["#4a4f55", "#3a3f48", 1.0],
	},
	"office":
	{
		"suit": ["#2c3546", "#2c3546", 1.0],
		"shirt_tie": ["#d6d2c6", "#3a3f48", 0.6],
		"sweater": ["#5a4a5e", "#3a3f48", 1.0],
		"blazer": ["#5c4a3a", "#3a3632", 1.0],
	},
	"medicine":
	{
		"scrubs": ["#3f6e6a", "#3f6e6a", 1.0],
		"labcoat": ["#d9d6cc", "#3a3f48", 0.5],
		"fatigues": ["#4b5135", "#4b5135", 1.0],
	},
}


## Draws the whole figure of [param c] for its direction and frame. Seen from the back while
## working (arms forward), the arms are drawn before the torso so the body hides the forearms
## reaching in front of it (owner fix 2026-11-28).
static func draw(c: BodyPainter) -> void:
	var side: bool = c.direction == "side"
	var arms_behind: bool = arms_hidden_by_body(c.direction, c.pose)
	var knees_up: bool = BodyPartsSeated.knees_in_front(c)
	var torso: BodyShape = _torso_shape(c)
	_join_sleeves(c, torso)
	if side:
		BodyLimbs.leg(c, "r", PortraitTones.cloth(_darker(_hex(c, 1))))
		BodyLimbs.arm(c, "r", PortraitTones.cloth(_darker(_hex(c, 0)), _sat(c)))
		if not knees_up:
			BodyLimbs.leg(c, "l", PortraitTones.cloth(_hex(c, 1)))
	elif not knees_up:
		BodyLimbs.leg(c, "l", PortraitTones.cloth(_hex(c, 1)))
		BodyLimbs.leg(c, "r", PortraitTones.cloth(_hex(c, 1)))
	if arms_behind:
		BodyLimbs.arm(c, "l", PortraitTones.cloth(_hex(c, 0), _sat(c)))
		BodyLimbs.arm(c, "r", PortraitTones.cloth(_hex(c, 0), _sat(c)))
	BodyPartsHead.draw_behind(c)
	BodyPartsHead.draw_neck(c)
	_torso(c, torso)
	BodyUniform.draw(c)
	BodyPartsHead.draw(c)
	if knees_up:
		BodyLimbs.leg(c, "l", PortraitTones.cloth(_hex(c, 1)))
		if not side:
			BodyLimbs.leg(c, "r", PortraitTones.cloth(_hex(c, 1)))
	if side:
		BodyLimbs.arm(c, "l", PortraitTones.cloth(_hex(c, 0), _sat(c)))
	elif not arms_behind:
		BodyLimbs.arm(c, "l", PortraitTones.cloth(_hex(c, 0), _sat(c)))
		BodyLimbs.arm(c, "r", PortraitTones.cloth(_hex(c, 0), _sat(c)))
	BodyUniform.sleeve_patch(c)


## True when the arms go under the torso: seen from the back with the arms forward.
static func arms_hidden_by_body(direction: String, pose: Dictionary) -> bool:
	return direction == "back" and pose.get("arms") == "forward"


## [top hex, trouser hex, top saturation] of the record's uniform.
static func _outfit(c: BodyPainter) -> Array:
	var field: Dictionary = OUTFITS.get(c.trait_of("field"), OUTFITS["office"])
	var found: Array = field.get(c.trait_of("variant"), field.values()[0])
	return found


## Top (0) or trouser (1) colour of the record's uniform.
static func _hex(c: BodyPainter, index: int) -> String:
	var hex: String = _outfit(c)[index]
	return hex


static func _sat(c: BodyPainter) -> float:
	var sat: float = _outfit(c)[2]
	return sat


## The tones of the uniform's top.
static func top_tones(c: BodyPainter) -> PackedColorArray:
	return PortraitTones.cloth(_hex(c, 0), _sat(c))


static func _darker(hex: String) -> String:
	return Color.html(hex).darkened(0.25).to_html(false)


## True for a lab coat, whose skirt hangs over the thighs.
static func has_coat(c: BodyPainter) -> bool:
	return c.trait_of("variant") == "labcoat"


## Unit row of the shoulders this frame.
static func shoulder_y(c: BodyPainter) -> int:
	return 29 + c.up


## Unit row of the waist (the bottom of the belt).
static func waist_y(c: BodyPainter) -> int:
	return 58 + c.up


## Unit row of the crotch.
static func crotch_y(c: BodyPainter) -> int:
	return waist_y(c) + 12


## Row of a lab coat's hem: over the thighs standing, shorter seated.
static func coat_hem(c: BodyPainter) -> int:
	return waist_y(c) + (24 if c.pose.get("legs", "stand") == "stand" else 14)


## Half-width of the waist (the belt) from the front.
static func waist_half(c: BodyPainter) -> int:
	return c.shoulder - 5


static func _torso_shape(c: BodyPainter) -> BodyShape:
	return BodyShape.poly(_side_outline(c) if c.direction == "side" else _front_outline(c), 2)


## Makes the torso and the sleeves one form at the shoulders, as in the portrait: they part
## from the armpit down (owner note 2026-12-23: the arms looked detached).
static func _join_sleeves(c: BodyPainter, torso: BodyShape) -> void:
	var form: BodyShape = torso.union(BodyShape.limb(BodyLimbs.sleeve(c, "l")))
	if c.direction != "side":
		form.add(BodyShape.limb(BodyLimbs.sleeve(c, "r")))
	var sy: int = shoulder_y(c)
	c.join(form, Vector2i(BodyShape.pixel(sy + 7), BodyShape.pixel(sy + 17)))


## The torso, narrowing from the shoulders to the waist, the coat skirt of a lab coat (shorter
## when seated), and the belt.
static func _torso(c: BodyPainter, shape: BodyShape) -> void:
	c.shaded_joined(shape, top_tones(c))
	if has_coat(c):
		return
	var waist: int = waist_y(c)
	var half: int = (c.depth - 1) if c.direction == "side" else waist_half(c)
	var belt: BodyShape = BodyShape.rect(CX - half, waist - 2.5, CX + half, waist)
	c.shaded(belt, PortraitTones.cloth(BELT))


## The outline from the front or back, down the right side and up the left.
static func _front_outline(c: BodyPainter) -> PackedVector2Array:
	var sy: int = shoulder_y(c)
	var waist: int = waist_y(c)
	var coat: bool = has_coat(c)
	var half: float = c.shoulder
	var mid: float = waist_half(c) + (1.5 if coat else 0.7)
	var hem: float = (coat_hem(c) if coat else waist) + 1.0
	var end: float = c.hip + 2.0 if coat else mid
	var right: Array[Vector2] = [
		Vector2(4.0, sy - 1.5),
		Vector2(6.5, sy - 0.4),
		Vector2(half - 2.0, sy + 1.2),
		Vector2(half, sy + 5.0),
		Vector2(half - 0.4, sy + 13.0),
		Vector2(mid - (0.8 if c.female else 0.0), waist - 8.0),
		Vector2(mid, waist - 1.0),
		Vector2(end, hem),
		Vector2(end, hem),
	]
	var out := PackedVector2Array()
	for point: Vector2 in right:
		out.append(Vector2(CX + 0.5 + point.x, point.y))
	right.reverse()
	for point: Vector2 in right:
		out.append(Vector2(CX + 0.5 - point.x, point.y))
	return out


## The outline from the right side: a chest that comes forward, a straight back with a hollow
## above the belt.
static func _side_outline(c: BodyPainter) -> PackedVector2Array:
	var sy: int = shoulder_y(c)
	var waist: int = waist_y(c)
	var coat: bool = has_coat(c)
	var hem: float = (coat_hem(c) if coat else waist) + 1.0
	var flare: float = 1.5 if coat else 0.0
	var deep: float = c.depth
	var x: float = CX + 0.5
	return PackedVector2Array(
		[
			Vector2(x - 3.5, sy - 1.5),
			Vector2(x + 4.0, sy - 0.5),
			Vector2(x + deep - 1.0, sy + 5.0),
			Vector2(x + deep + (2.2 if c.female else 0.8), sy + 12.0),
			Vector2(x + deep - 0.8, waist - 9.0),
			Vector2(x + deep - 0.6, waist - 1.0),
			Vector2(x + deep - 0.6 + flare, hem),
			Vector2(x + deep - 0.6 + flare, hem),
			Vector2(x - deep + 0.6 - flare, hem),
			Vector2(x - deep + 0.6 - flare, hem),
			Vector2(x - deep + 0.6, waist - 1.0),
			Vector2(x - deep + 2.0, waist - 8.0),
			Vector2(x - deep - 0.2, sy + 11.0),
			Vector2(x - deep + 1.5, sy + 3.0),
		]
	)
