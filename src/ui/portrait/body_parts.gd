class_name BodyParts
extends RefCounted
## The body layer of the full-body sprite: the torso and the uniform on it, in the uniform
## colours of the portrait (PortraitPartsOutfit), and the order the whole figure is drawn in.
## Limbs are in BodyLimbs (BodyPartsSeated when seated); head, hair and face in BodyPartsHead.
## Proportions (owner fix 2026-12-12, the bodies read as a box on sticks): about seven and a
## half heads tall, the waist a third of the way down, legs half the height, a torso that
## narrows from the shoulders to the waist, hips under the belt and arms that reach the top of
## the thighs. Layers, back to front: far limbs, torso, uniform details, head, near limbs
## (knees drawn up go over the body); from the back, working arms show elbows out and the
## forearms go in behind.
## Bible: docs/content/portraits.md ("Uniform variant by field")

const CX: int = BodyPainter.CX
const BELT := "#2a2622"
const BRASS := "#c9a35a"
const SHIRT := "#d9d4c8"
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
const TIES: Array[String] = ["officer", "command", "suit", "shirt_tie", "blazer"]
const ZIPS: Array[String] = ["standard", "expedition", "coverall", "fatigues", "jacket"]
const PATCHES: Array[String] = ["standard", "expedition", "coverall", "fatigues", "jacket"]


## Draws the whole figure of [param c] for its direction and frame. Seen from the back while
## working (arms forward), the arms are drawn before the torso so the body hides the forearms
## reaching in front of it (owner fix 2026-11-28).
static func draw(c: BodyPainter) -> void:
	var side: bool = c.direction == "side"
	var arms_behind: bool = arms_hidden_by_body(c.direction, c.pose)
	var knees_up: bool = BodyPartsSeated.knees_in_front(c)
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
	BodyPartsHead.draw_neck(c)
	_torso(c)
	_details(c)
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
	_sleeve_patch(c)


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


static func _top(c: BodyPainter) -> PackedColorArray:
	return PortraitTones.cloth(_hex(c, 0), _sat(c))


static func _darker(hex: String) -> String:
	return Color.html(hex).darkened(0.25).to_html(false)


static func _coat(c: BodyPainter) -> bool:
	return c.trait_of("variant") == "labcoat"


## Row of the shoulders, of the waist (belt bottom) and of the crotch this frame.
static func shoulder_y(c: BodyPainter) -> int:
	return 29 + c.up


static func waist_y(c: BodyPainter) -> int:
	return 58 + c.up


static func crotch_y(c: BodyPainter) -> int:
	return waist_y(c) + 12


## Row of a lab coat's hem: over the thighs standing, shorter seated.
static func coat_hem(c: BodyPainter) -> int:
	return waist_y(c) + (24 if c.pose.get("legs", "stand") == "stand" else 14)


## Half-width of the waist (the belt) from the front.
static func waist_half(c: BodyPainter) -> int:
	return c.shoulder - (4 if c.female else 5)


## The torso, narrowing from the shoulders to the waist, the coat skirt of a lab coat (shorter
## when seated), and the belt.
static func _torso(c: BodyPainter) -> void:
	var sy: int = shoulder_y(c)
	var waist: int = waist_y(c)
	var hem: int = coat_hem(c) if _coat(c) else waist
	var side: bool = c.direction == "side"
	var half: int = c.depth if side else c.shoulder
	var mid: int = c.depth - 1 if side else waist_half(c)
	var low: int = c.depth - 1 if side else c.hip
	var flare: int = 2 if _coat(c) else 0
	var neck: int = 3 if side else 4
	var chest: int = (2 if c.female else 1) if side else 0
	var end: int = (low if _coat(c) else mid) + flare
	var points: Array[Vector2i] = [
		Vector2i(CX - neck, sy - 1),
		Vector2i(CX + neck + 1, sy - 1),
		Vector2i(CX + half - 4, sy + 2),
		Vector2i(CX + half, sy + 6),
		Vector2i(CX + half + chest, sy + 13),
		Vector2i(CX + mid + 1, waist - 6),
		Vector2i(CX + mid + 1, waist),
		Vector2i(CX + end + 1, hem + 1),
		Vector2i(CX - end, hem + 1),
		Vector2i(CX - mid, waist),
		Vector2i(CX - mid + (2 if side else 0), waist - 6),
		Vector2i(CX - half + 1, sy + 13),
		Vector2i(CX - half + 1, sy + 6),
		Vector2i(CX - half + 5, sy + 2),
	]
	c.shaded(BodyPainter.poly(points), _top(c))
	if _coat(c):
		return
	var belt_x: int = (c.depth - 1) if side else mid
	var belt: PackedByteArray = BodyPainter.rect(CX - belt_x, waist - 3, CX + belt_x + 1, waist)
	c.shaded(belt, PortraitTones.cloth(BELT))
	if c.direction == "front":
		c.dot(CX, waist - 2, PortraitTones.cloth(BRASS)[PortraitTones.LIGHT])


## Collar, tie, zipper, straps, vest panels, coat opening, epaulettes and shoulder patch.
static func _details(c: BodyPainter) -> void:
	var variant: String = c.trait_of("variant")
	var sy: int = shoulder_y(c)
	var top: PackedColorArray = _top(c)
	var accent_hex: String = PortraitRamp.ACCENTS.get(c.trait_of("field"), BRASS)
	var accent: PackedColorArray = PortraitTones.cloth(accent_hex)
	if variant == "vest":
		_vest(c, accent)
	if c.direction == "back":
		c.hline(CX - 3, CX + 3, sy, top[PortraitTones.OUTLINE])
		if _coat(c):
			c.vline(CX, waist_y(c), coat_hem(c) - 1, top[PortraitTones.SHADOW])
		return
	if c.direction == "side":
		return
	_front_details(c, variant, accent)


static func _front_details(c: BodyPainter, variant: String, accent: PackedColorArray) -> void:
	var sy: int = shoulder_y(c)
	var top: PackedColorArray = _top(c)
	if _coat(c):
		var under: String = "#3f6e6a" if c.trait_of("field") == "medicine" else "#2b3340"
		var v: Array[Vector2i] = [
			Vector2i(CX - 5, sy), Vector2i(CX + 1, sy + 18), Vector2i(CX + 6, sy)
		]
		c.shaded(BodyPainter.poly(v), PortraitTones.cloth(under))
		c.vline(CX, sy + 18, coat_hem(c) - 1, top[PortraitTones.SHADOW])
	elif variant in TIES:
		var v: Array[Vector2i] = [
			Vector2i(CX - 4, sy), Vector2i(CX + 1, sy + 10), Vector2i(CX + 5, sy)
		]
		c.shaded(BodyPainter.poly(v), PortraitTones.cloth(SHIRT, 0.5))
		var tie_hex: String = "#7a2e24" if variant == "shirt_tie" else "#262a22"
		if c.trait_of("field") == "office" and variant != "shirt_tie":
			tie_hex = PortraitRamp.ACCENTS["office"]
		c.vline(CX, sy + 1, sy + 15, PortraitTones.cloth(tie_hex)[PortraitTones.LIGHT])
		c.vline(CX + 1, sy + 1, sy + 14, PortraitTones.cloth(tie_hex)[PortraitTones.SHADOW])
	elif variant == "scrubs" or variant == "sweater":
		var v: Array[Vector2i] = [
			Vector2i(CX - 4, sy), Vector2i(CX + 1, sy + 6), Vector2i(CX + 5, sy)
		]
		c.shaded(BodyPainter.poly(v), c.skin)
	if variant in ZIPS:
		c.vline(CX, sy + 2, waist_y(c) - 4, top[PortraitTones.OUTLINE])
	if variant == "expedition" or variant == "overalls":
		for s: int in [-1, 1]:
			c.vline(CX + s * 7, sy + 1, waist_y(c) - 4, top[PortraitTones.OUTLINE])
	if variant == "officer" or variant == "command":
		for s: int in [-1, 1]:
			c.hline(
				CX + s * (c.shoulder - 3),
				CX + s * (c.shoulder - 1),
				sy + 1,
				accent[PortraitTones.LIGHT]
			)


## The field's patch, on the sleeve that faces the light (the near one from the side).
static func _sleeve_patch(c: BodyPainter) -> void:
	if c.direction == "back" or not c.trait_of("variant") in PATCHES:
		return
	var accent: String = PortraitRamp.ACCENTS.get(c.trait_of("field"), BRASS)
	var x: int = CX - 3 if c.direction == "side" else CX - c.shoulder - 1
	var y: int = shoulder_y(c) + 9
	c.shaded(BodyPainter.rect(x, y, x + 3, y + 3), PortraitTones.cloth(accent))


static func _vest(c: BodyPainter, accent: PackedColorArray) -> void:
	var sy: int = shoulder_y(c)
	var bottom: int = waist_y(c) - 4
	if c.direction == "side":
		c.shaded(BodyPainter.rect(CX - c.depth + 2, sy + 2, CX + c.depth - 2, bottom), accent)
		return
	if c.direction == "back":
		c.shaded(BodyPainter.rect(CX - c.hip + 1, sy + 2, CX + c.hip - 1, bottom), accent)
		return
	for s: int in [-1, 1]:
		var inner: int = CX + s * 3
		var outer: int = CX + s * (c.hip - 1)
		c.shaded(
			BodyPainter.rect(mini(inner, outer), sy + 2, maxi(inner, outer), bottom), accent, 1
		)
