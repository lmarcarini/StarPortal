class_name PortraitPartsOutfit
extends RefCounted
## The uniform layer of a portrait, by the record's "field" and "variant"
## (docs/content/portraits.md, "Uniform variant by field"), each with its field's accent:
## Military red patch, Science blue, Engineering orange, Office brass, Medicine pale badge.
## Bible: docs/content/portraits.md

const CX: int = PortraitCanvas.CX
const RED_CROSS := Color8(150, 40, 36)
const PEN := Color8(40, 60, 120)
const PRINT := Color8(70, 78, 90)
const TUBE: String = "#2c3036"
const COAT: String = "#d9d6cc"
const SCRUBS: String = "#3f6e6a"
const _MILITARY_BASE: Dictionary[String, String] = {
	"standard": "#4b5135",
	"officer": "#3b4232",
	"expedition": "#5d5a3e",
	"casual": "#24282c",
	"command": "#2b3446"
}
const _ENGINEERING_BASE: Dictionary[String, String] = {
	"coverall": "#6d5a3c", "vest": "#4a4f55", "jacket": "#3a3d40", "casual": "#4a4f55"
}
const _OFFICE_BASE: Dictionary[String, String] = {
	"suit": "#2c3546", "shirt_tie": "#d6d2c6", "sweater": "#5a4a5e", "blazer": "#5c4a3a"
}


## Paints the record's uniform on the torso.
static func draw(canvas: PortraitCanvas) -> void:
	var torso: PortraitMask = PortraitTorso.build(canvas)
	var variant: String = canvas.trait_of("variant")
	match canvas.trait_of("field"):
		"military":
			_military(canvas, torso, variant)
		"science":
			_science(canvas, torso, variant)
		"engineering":
			_engineering(canvas, torso, variant)
		"medicine":
			_medicine(canvas, torso, variant)
		"kindred":
			KindredGarb.draw(canvas, torso, variant)
		_:
			_office(canvas, torso, variant)


static func _military(canvas: PortraitCanvas, torso: PortraitMask, variant: String) -> void:
	var base: String = _MILITARY_BASE.get(variant, _MILITARY_BASE["standard"])
	canvas.cloth(torso, PortraitTones.cloth(base))
	match variant:
		"casual":
			PortraitOutfitKit.crew_neck(canvas, base)
			_dog_tags(canvas)
		"officer", "command":
			_dress(canvas, base, variant == "command")
		_:
			PortraitOutfitKit.zipper(canvas)
			PortraitOutfitKit.stand_collar(canvas, base)
			PortraitOutfitKit.pockets(canvas, base)
			PortraitOutfitKit.epaulettes(canvas, base)
			PortraitOutfitKit.patch(canvas, PortraitRamp.ACCENTS["military"])
			if variant == "expedition":
				PortraitOutfitKit.straps(canvas, "#3a3a2c")
				_radio(canvas)


static func _dress(canvas: PortraitCanvas, base: String, ribbons: bool) -> void:
	PortraitOutfitKit.shirt_v(canvas, "#c9c3b0")
	PortraitOutfitKit.shirt_collar(canvas, "#c9c3b0")
	PortraitOutfitKit.tie(canvas, "#262a22")
	PortraitOutfitKit.lapels(canvas, base)
	PortraitOutfitKit.epaulettes(canvas, base, "#c9a35a")
	if not ribbons:
		return
	var colours: Array[String] = ["#a03a2c", "#2f5f86", "#c9a35a", "#5a7a3a"]
	for i: int in 8:
		var x: int = CX + 19 + (i % 4) * 3
		var tones: PackedColorArray = PortraitTones.cloth(colours[(i * 3 + i / 4) % 4])
		canvas.hline(x, x + 2, 88 + (i / 4) * 3, tones[6])
		canvas.hline(x, x + 2, 89 + (i / 4) * 3, tones[4])


static func _dog_tags(canvas: PortraitCanvas) -> void:
	var steel: PackedColorArray = PortraitTones.cloth("#9aa0a6")
	for k: int in range(0, 13):
		canvas.dot(CX - 8 + k / 2, PortraitTorso.NECK_Y + 4 + k, steel[4 if k % 2 == 0 else 2])
		canvas.dot(CX + 8 - k / 2, PortraitTorso.NECK_Y + 4 + k, steel[4 if k % 2 == 0 else 2])
	var tag: PortraitMask = PortraitMask.rect(CX - 2, 89, CX + 2, 95)
	canvas.cloth(tag, steel, 0.08)
	canvas.drop_shadow(tag)


static func _radio(canvas: PortraitCanvas) -> void:
	var box: PortraitMask = PortraitMask.rect(CX + 13, 82, CX + 19, 93)
	canvas.cloth(box, PortraitTones.cloth("#33343a"))
	canvas.drop_shadow(box)
	canvas.hline(CX + 15, CX + 17, 85, Color8(18, 18, 22))
	canvas.hline(CX + 15, CX + 17, 87, Color8(18, 18, 22))
	canvas.dot(CX + 17, 90, Color8(196, 70, 50))


static func _science(canvas: PortraitCanvas, torso: PortraitMask, variant: String) -> void:
	var accent: String = PortraitRamp.ACCENTS["science"]
	match variant:
		"labcoat":
			canvas.cloth(torso, PortraitTones.cloth(COAT, 0.5))
			PortraitOutfitKit.shirt_v(canvas, accent, 30, 12)
			PortraitOutfitKit.shirt_collar(canvas, accent)
			PortraitOutfitKit.lapels(canvas, COAT)
			_pens(canvas)
		"shirt_tie":
			canvas.cloth(torso, PortraitTones.cloth("#8fa6b8", 0.7))
			PortraitOutfitKit.tie(canvas, accent)
			PortraitOutfitKit.shirt_collar(canvas, "#a9bccb")
			PortraitOutfitKit.badge(canvas, "#d8d2c4", PRINT)
		"overalls":
			canvas.cloth(torso, PortraitTones.cloth("#8b8f8c"))
			PortraitOutfitKit.crew_neck(canvas, "#8b8f8c")
			PortraitOutfitKit.straps(canvas, "#46545c")
			PortraitOutfitKit.patch(canvas, accent, CX - 4, 88)
		_:
			canvas.cloth(torso, PortraitTones.cloth("#6b5a4a"))
			PortraitOutfitKit.roll_neck(canvas, "#6b5a4a")
			PortraitOutfitKit.badge(canvas, accent, PortraitTones.cloth(accent)[7])


static func _pens(canvas: PortraitCanvas) -> void:
	for y: int in range(91, 96):
		canvas.blend(CX + 20, y, Color.BLACK, 0.25)
		canvas.blend(CX + 30, y, Color.BLACK, 0.25)
	canvas.hline(CX + 20, CX + 30, 90, PortraitTones.cloth(COAT, 0.5)[2])
	for y: int in range(87, 90):
		canvas.dot(CX + 22, y, PEN)
		canvas.dot(CX + 25, y, RED_CROSS)


static func _engineering(canvas: PortraitCanvas, torso: PortraitMask, variant: String) -> void:
	var base: String = _ENGINEERING_BASE.get(variant, _ENGINEERING_BASE["casual"])
	var accent: String = PortraitRamp.ACCENTS["engineering"]
	canvas.cloth(torso, PortraitTones.cloth(base))
	match variant:
		"coverall":
			PortraitOutfitKit.zipper(canvas)
			PortraitOutfitKit.stand_collar(canvas, base)
			PortraitOutfitKit.pockets(canvas, base)
			PortraitOutfitKit.patch(canvas, accent)
		"vest":
			PortraitOutfitKit.crew_neck(canvas, base)
			_vest(canvas, accent)
		"jacket":
			_band(canvas, torso, accent)
			PortraitOutfitKit.zipper(canvas)
			PortraitOutfitKit.stand_collar(canvas, base)
		_:
			PortraitOutfitKit.crew_neck(canvas, base)
			PortraitOutfitKit.badge(canvas, accent, PortraitTones.cloth(accent)[1])


static func _vest(canvas: PortraitCanvas, accent: String) -> void:
	for s: int in [-1, 1]:
		var points: Array[Vector2i] = [
			Vector2i(CX + s * 13, 74),
			Vector2i(CX + s * 25, 78),
			Vector2i(CX + s * 28, 96),
			Vector2i(CX + s * 5, 96),
			Vector2i(CX + s * 7, 84),
		]
		PortraitOutfitKit.piece(canvas, points, accent)
		var stripe: Array[Vector2i] = [
			Vector2i(CX + s * 17, 76),
			Vector2i(CX + s * 21, 77),
			Vector2i(CX + s * 21, 96),
			Vector2i(CX + s * 16, 96),
		]
		canvas.cloth(PortraitMask.poly(stripe), PortraitTones.cloth("#d8d8cc"), 0.05)


## A band of the accent colour across the chest, following the torso's outline.
static func _band(canvas: PortraitCanvas, torso: PortraitMask, accent: String) -> void:
	canvas.cloth(torso.intersect(PortraitMask.band(87, 90)), PortraitTones.cloth(accent), 0.06)


static func _office(canvas: PortraitCanvas, torso: PortraitMask, variant: String) -> void:
	var base: String = _OFFICE_BASE.get(variant, _OFFICE_BASE["suit"])
	var accent: String = PortraitRamp.ACCENTS["office"]
	canvas.cloth(torso, PortraitTones.cloth(base, 0.6 if variant == "shirt_tie" else 1.0))
	match variant:
		"shirt_tie":
			PortraitOutfitKit.tie(canvas, "#7a2e24")
			PortraitOutfitKit.shirt_collar(canvas, "#dcd8ce")
		"sweater":
			PortraitOutfitKit.vneck(canvas, 9)
			PortraitOutfitKit.shirt_v(canvas, "#d9d4c8", 15, 11)
			PortraitOutfitKit.vneck(canvas, 7)
			PortraitOutfitKit.shirt_collar(canvas, "#d9d4c8")
		"blazer":
			PortraitOutfitKit.shirt_v(canvas, "#34363c", 26, 12)
			PortraitOutfitKit.roll_neck(canvas, "#34363c")
			PortraitOutfitKit.lapels(canvas, base)
		_:
			PortraitOutfitKit.shirt_v(canvas, "#d9d4c8")
			PortraitOutfitKit.shirt_collar(canvas, "#d9d4c8")
			PortraitOutfitKit.tie(canvas, accent)
			PortraitOutfitKit.lapels(canvas, base)


static func _medicine(canvas: PortraitCanvas, torso: PortraitMask, variant: String) -> void:
	match variant:
		"fatigues":
			var olive: String = "#4b5135"
			canvas.cloth(torso, PortraitTones.cloth(olive))
			PortraitOutfitKit.zipper(canvas)
			PortraitOutfitKit.stand_collar(canvas, olive)
			PortraitOutfitKit.pockets(canvas, olive)
			_red_cross(canvas)
		"labcoat":
			canvas.cloth(torso, PortraitTones.cloth(COAT, 0.5))
			PortraitOutfitKit.shirt_v(canvas, SCRUBS, 30, 12)
			PortraitOutfitKit.vneck(canvas, 11)
			PortraitOutfitKit.lapels(canvas, COAT)
			PortraitOutfitKit.badge(canvas, PortraitRamp.ACCENTS["medicine"], PRINT)
		_:
			canvas.cloth(torso, PortraitTones.cloth(SCRUBS))
			PortraitOutfitKit.vneck(canvas, 13)
			_stethoscope(canvas)
			PortraitOutfitKit.badge(canvas, PortraitRamp.ACCENTS["medicine"], PRINT)


static func _red_cross(canvas: PortraitCanvas) -> void:
	var x: int = CX - canvas.shoulder + 8
	var mask: PortraitMask = PortraitMask.rect(x - 4, 86, x + 5, 95)
	canvas.cloth(mask, PortraitTones.cloth(PortraitRamp.ACCENTS["medicine"]), 0.1)
	for k: int in range(-3, 4):
		for wide: int in 2:
			canvas.dot(x + wide, 90 + k + (1 if k > 0 else 0), RED_CROSS)
			canvas.dot(x + k + (1 if k > 0 else 0), 90 + wide, RED_CROSS)


## The tubes hang from the neck and meet the chest piece.
static func _stethoscope(canvas: PortraitCanvas) -> void:
	var tube: PackedColorArray = PortraitTones.cloth(TUBE)
	for k: int in 22:
		for s: int in [-1, 1]:
			var x: int = CX + s * (12 - k * k / 90)
			canvas.dot(x, PortraitTorso.NECK_Y + 2 + k, tube[5])
			canvas.dot(x + 1, PortraitTorso.NECK_Y + 2 + k, tube[2])
	var steel: PackedColorArray = PortraitTones.cloth("#9aa0a6")
	var disc: PortraitMask = PortraitMask.ellipse(CX - 7, 93, 3, 3)
	canvas.cloth(disc, steel, 0.1)
	canvas.drop_shadow(disc)
