class_name PersonLook
extends RefCounted
## What a 3D person is put together from, read off the appearance record (trial, 2026-12-28): which
## pieces of art/3d/people/person_*.glb, how far each shape is pushed, which paint the uniform has
## and every colour. The same record and colours as the portrait and the sprite. Rules only:
## [PersonMesh] builds the mesh and [StaffBody3D] shows it.
## Bible: docs/content/portraits.md ("The appearance record")

## The cut and the paint of each uniform variant. A variant in two fields is dressed alike.
const CUTS: Dictionary[String, Array] = {
	"standard": ["top_shirt", "zipped"],
	"expedition": ["top_shirt", "zipped"],
	"coverall": ["top_shirt", "zipped"],
	"fatigues": ["top_shirt", "zipped"],
	"overalls": ["top_shirt", "zipped"],
	"jacket": ["top_jacket", "zipped"],
	"officer": ["top_jacket", "suit"],
	"command": ["top_jacket", "suit"],
	"suit": ["top_jacket", "suit"],
	"blazer": ["top_jacket", "suit"],
	"labcoat": ["top_coat", "coat"],
	"shirt_tie": ["top_shirt", "shirt"],
	"vest": ["top_jacket", "vest"],
	"casual": ["top_shirt", "plain"],
	"sweater": ["top_jacket", "plain"],
	"scrubs": ["top_jacket", "plain"],
}
const DEFAULT_CUT: Array = ["top_shirt", "plain"]
const SHIRT := "#d9d4c8"
const BADGE := "#d8d2c4"
const LEATHER := "#2a2622"
const RED_TIE := "#7a2e24"
const ROLL_NECK := "#34363c"
const DARK_TIE := "#262a22"
const HI_VIS := "#c9641e"
## Record keys whose value names a shape ("jaw" + "broad" = "jaw_broad").
const SHAPE_KEYS: Array[String] = ["head", "jaw", "eyes", "nose", "mouth"]
## A person of "height" 0, against the model's own height, and what one step of "height" adds.
const SEX_SCALE: Dictionary[String, float] = {"male": 1.0, "female": 1.07}
const HEIGHT_STEP: float = 0.009
## Shapes the record does not name, pushed -1 to 1 by the person's own seed so that no two faces
## are alike, and how strongly.
const OWN_SHAPES: Dictionary[String, float] = {
	"own_smile": 0.4,
	"own_brows": 0.6,
	"own_gap": 0.6,
	"own_slant": 0.6,
	"own_bridge": 0.6,
	"own_cheeks": 0.6,
	"own_chin": 0.9,
	"own_lips": 0.9,
}
## The levels of detail, by the end of the model's file name: the base's cut-away, the Gate hall,
## and portraits.
const FAR: String = "_far"
const HALL: String = ""
const NEAR: String = "_near"
## Accessory colours.
const WEAR: Dictionary[String, String] = {
	"glasses": "#1c1d20", "patch": "#17171a", "scar": "#8c4a40"
}


## The model of [param record]'s sex at the level of detail [param detail] ([constant FAR],
## [constant HALL] or [constant NEAR]).
static func model_path(record: Dictionary, detail: String = HALL) -> String:
	return "res://art/3d/people/person_%s%s.glb" % [_sex(record), detail]


## The number a person's own small differences are drawn from, always the same for one record.
static func own_seed(record: Dictionary) -> int:
	return hash(str(record))


## The pieces that make up [param record]'s person, by the material they take.
static func pieces(record: Dictionary) -> Dictionary[String, Array]:
	var hair: Array[String] = ["hair_%s" % _hair(record)]
	if _sex(record) == "female" and record.get("hair") in ["buzz", "ponytail", "bun"]:
		hair.append("hair_wisps")
	var brows: String = "brows_fine_%s" if _sex(record) == "female" else "brows_%s"
	hair.append(brows % record.get("brows", "straight"))
	if record.get("facial_hair") in ["moustache", "beard"]:
		hair.append("beard_%s" % record.get("facial_hair"))
	var cloth: Array[String] = [str(_cut(record)[0]), "trousers", "boots"]
	if cloth[0] == "top_shirt":
		cloth.append("belt")
	var out: Dictionary[String, Array] = {
		"cloth": cloth,
		"skin": ["head", "hands"],
		"eyes": ["eyes"],
		"hair": hair,
	}
	if WEAR.has(record.get("accessory", "none")):
		out["wear"] = ["wear_%s" % record.get("accessory")]
	return out


## How far each shape is pushed for [param record], shape name to weight.
static func shapes(record: Dictionary) -> Dictionary[String, float]:
	var out: Dictionary[String, float] = {}
	for key: String in SHAPE_KEYS:
		if record.get(key, "neutral") != "neutral":
			out["%s_%s" % [key, record.get(key)]] = 1.0
	out["face_width"] = float(str(record.get("face_width", 0)))
	if record.get("build") in ["slim", "broad"]:
		out[str(record.get("build"))] = 1.0
	if record.get("age") == "older":
		out["older"] = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = own_seed(record)
	for shape: String in OWN_SHAPES:
		out[shape] = rng.randf_range(-1.0, 1.0) * OWN_SHAPES[shape]
	return out


## The whole figure's scale.
static func scale(record: Dictionary) -> float:
	var steps: float = float(str(record.get("height", 0)))
	return SEX_SCALE.get(_sex(record), 1.0) * (1.0 + steps * HEIGHT_STEP)


## The paint of the uniform.
static func paint_path(record: Dictionary) -> String:
	return "res://art/3d/people/uniform_%s.png" % _cut(record)[1]


## The paint of the uniform's front, for portraits.
static func front_path(record: Dictionary) -> String:
	var front: String = "blazer" if record.get("variant") == "blazer" else str(_cut(record)[1])
	return "res://art/3d/people/front_%s.png" % front


## The uniform's colours: "top", "legs", "accent", "second" and "leather".
static func cloth_colours(record: Dictionary) -> Dictionary[String, Color]:
	var field: String = record.get("field", "office")
	var variant: String = record.get("variant", "suit")
	var outfits: Dictionary = BodyParts.OUTFITS.get(field, {})
	var outfit: Array = outfits.get(variant, ["#4a4f55", "#3a3f48", 1.0])
	var accent: String = PortraitRamp.ACCENTS.get(field, SHIRT)
	var second: String = BADGE
	match str(_cut(record)[1]):
		"suit":
			second = SHIRT
			accent = accent if field == "office" else DARK_TIE
			if variant == "blazer":
				second = ROLL_NECK
				accent = ROLL_NECK
		"shirt":
			accent = accent if field == "science" else RED_TIE
		"coat":
			second = "#3f6e6a" if field == "medicine" else "#8fa6b8"
		"vest":
			accent = HI_VIS
			second = "#d8d8cc"
	return {
		"top": Color.html(str(outfit[0])),
		"legs": Color.html(str(outfit[1])),
		"accent": Color.html(accent),
		"second": Color.html(second),
		"leather": Color.html(LEATHER),
	}


## The colours of the body: "skin", "hair", "eye" and "wear".
static func body_colours(record: Dictionary) -> Dictionary[String, Color]:
	var skin: int = clampi(int(str(record.get("skin", 0))), 0, PortraitRamp.SKINS.size() - 1)
	var eye: int = clampi(int(str(record.get("eye_colour", 0))), 0, PortraitRamp.EYES.size() - 1)
	return {
		"skin": Color.html(PortraitRamp.SKINS[skin]),
		"hair": Color.html(PortraitRamp.hair_hex(record)),
		"eye": Color.html(PortraitRamp.EYES[eye]),
		"wear": Color.html(str(WEAR.get(str(record.get("accessory", "none")), LEATHER))),
	}


## What age and the job left on the face: "folds", "tired" and "scar", each 0 to 1.
static func marks(record: Dictionary) -> Dictionary[String, float]:
	var age: String = record.get("age", "adult")
	var soft: float = 0.5 if _sex(record) == "female" else 1.0
	return {
		"folds": soft * (0.8 if age == "older" else (0.0 if age == "young" else 0.12)),
		"tired": soft * (0.7 if age == "older" else 0.2),
		"scar": 1.0 if record.get("accessory") == "scar" else 0.0,
	}


## How much stubble shows, 0 to 1.
static func stubble(record: Dictionary) -> float:
	return 0.55 if record.get("facial_hair") in ["stubble", "beard"] else 0.0


static func _sex(record: Dictionary) -> String:
	return "female" if record.get("sex") == "female" else "male"


## A woman's curls also stand round her neck, and her cropped hair is longer on top.
static func _hair(record: Dictionary) -> String:
	var style: String = record.get("hair", "side")
	if _sex(record) == "female":
		return {"curly": "curls", "military": "crop"}.get(style, style)
	return style


static func _cut(record: Dictionary) -> Array:
	return CUTS.get(str(record.get("variant", "")), DEFAULT_CUT)
