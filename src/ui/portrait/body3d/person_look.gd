class_name PersonLook
extends RefCounted
## What a 3D person is put together from, read off the appearance record: which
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
	"weaver": ["top_coat", "tunic"],
	"carter": ["top_coat", "tunic"],
	"elder": ["top_coat", "tunic"],
}
const DEFAULT_CUT: Array = ["top_shirt", "plain"]
const SHIRT := "#d9d4c8"
const BADGE := "#d8d2c4"
const LEATHER := "#2a2622"
const RED_TIE := "#7a2e24"
const ROLL_NECK := "#34363c"
const DARK_TIE := "#262a22"
const HI_VIS := "#c9641e"
## What each value of a record's key does to the neutral face: a shape and how strongly.
const FEATURES: Dictionary[String, Dictionary] = {
	"build": {"broad": ["face_broad", 0.55], "slim": ["face_slim", 0.4]},
	"jaw":
	{"broad": ["face_broad", 0.25], "narrow": ["face_slim", 0.25], "angular": ["face_chin", 0.35]},
	"head":
	{"round": ["face_cheeks", 0.7], "long": ["face_chin", 0.6], "square": ["face_broad", 0.25]},
	"eyes":
	{"round": ["eyes_big", 0.7], "small": ["eyes_big", -0.4], "narrow": ["eyes_narrow", 0.6]},
	"nose":
	{"short": ["nose_button", 0.8], "long": ["nose_hooked", 0.7], "wide": ["nose_wide", 0.8]},
	"mouth": {"thin": ["mouth_thin", 0.6], "wide": ["mouth_wide", 0.6]},
	"age": {"adult": ["face_older", 0.12], "older": ["face_older", 0.95]},
}
## How strong those that a people also has are beside its own (PersonAncestry).
const BESIDE_ANCESTRY: float = 0.6
## The brows' shapes for each of the record's, one of which is the person's own.
const BROWS: Dictionary[String, Array] = {
	"straight": ["flat", "soft"], "angled": ["peaked", "slanted"], "thick": ["heavy", "bushy"]
}
## How much of the scalp's hair shows on the skin, by style, where it is not the usual.
const SCALP: Dictionary[String, float] = {"buzz": 0.72, "military": 0.82, "bald": 0.1}
const SCALP_USUAL: float = 0.96
## A person of "height" 0, against the model's own height, and what one step of "height" adds.
const SEX_SCALE: Dictionary[String, float] = {"male": 1.0, "female": 1.07}
const HEIGHT_STEP: float = 0.009
## The levels of detail, by the end of the model's file name: the base's cut-away, the Gate hall,
## and portraits.
const FAR: String = "_far"
const HALL: String = ""
const NEAR: String = "_near"


## The model of [param record]'s sex at the level of detail [param detail] ([constant FAR],
## [constant HALL] or [constant NEAR]).
static func model_path(record: Dictionary, detail: String = HALL) -> String:
	if AlienFigure.has(record):
		return AlienFigure.model_path(record, detail)
	return "res://art/3d/people/person_%s%s.glb" % [_sex(record), detail]


## The number a person's own small differences are drawn from, always the same for one record.
static func own_seed(record: Dictionary) -> int:
	return hash(str(record))


## The pieces that make up [param record]'s person at the level of detail [param detail], by the
## material they take. A portrait has shoulders of its own.
static func pieces(record: Dictionary, detail: String = HALL) -> Dictionary[String, Array]:
	var cloth: Array[String] = [str(_cut(record)[0]), "trousers", "boots"]
	if cloth[0] == "top_shirt":
		cloth.append("belt")
	var skin: Array[String] = ["head", "hands"]
	if detail == NEAR:
		cloth = ["bust", "collar_%s" % collar(record)]
		skin = ["head"]
	var out: Dictionary[String, Array] = {
		"cloth": cloth, "skin": skin, "eyes": ["eyes"], "hair": _hair_pieces(record)
	}
	if not PersonWear.piece(record).is_empty():
		out["wear"] = [PersonWear.piece(record)]
	return out


## How far each shape is pushed for [param record], shape name to weight.
static func shapes(record: Dictionary) -> Dictionary[String, float]:
	var out: Dictionary[String, float] = {}
	if record.get("build") in ["slim", "broad"]:
		out[str(record.get("build"))] = 1.0
	if record.get("age") == "older":
		out["older"] = 1.0
	for key: String in FEATURES:
		var feature: Array = FEATURES[key].get(record.get(key), [])
		if not feature.is_empty():
			var much: float = 1.0 if key in ["build", "age"] else BESIDE_ANCESTRY
			_add(out, str(feature[0]), float(str(feature[1])) * much)
	var wide: float = float(str(record.get("face_width", 0)))
	_add(out, "face_broad" if wide > 0.0 else "face_slim", absf(wide) * 0.15)
	_add_own(out, record)
	if _hair(record) == "military":
		out["scalp_military"] = 1.0
	elif record.get("hair") == "buzz":
		out["scalp_buzz"] = 1.0
	elif record.get("hair") != "bald":
		out["scalp_hair"] = 1.0
	return out


## True for a person whose hair is parted on, or falls to, the other side.
static func is_flipped(record: Dictionary) -> bool:
	return own_seed(record) % 2 == 1


## The hairline of [param record]: how much of the common, the receding and the bald one it is.
static func hairline(record: Dictionary) -> Vector3:
	match record.get("hair"):
		"receding":
			return Vector3(0.0, 1.0, 0.0)
		"bald":
			return Vector3(0.0, 0.0, 1.0)
	return Vector3(1.0, 0.0, 0.0)


## How much of the hair's colour the scalp has, 0 to 1.
static func scalp(record: Dictionary) -> float:
	return SCALP.get(_hair(record), SCALP_USUAL)


## The collar of a portrait: "ring", "stand", or the folded "shirt" and "zipped".
static func collar(record: Dictionary) -> String:
	if record.get("variant") == "blazer":
		return "stand"
	var paints: Dictionary[String, String] = {
		"shirt": "shirt", "suit": "shirt", "zipped": "zipped", "coat": "stand", "vest": "stand"
	}
	return paints.get(str(_cut(record)[1]), "ring")


## The paint of [param record]'s face, one of its four pictures ("a" to "d").
static func face_path(record: Dictionary, picture: String) -> String:
	return "res://art/3d/people/face_%s_%s.png" % [_sex(record), picture]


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
	if KindredFigure.has(record):
		return KindredFigure.cloth_colours(record)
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
		"skin": PersonAncestry.skin(record, Color.html(PortraitRamp.SKINS[skin])),
		"hair": Color.html(PortraitRamp.hair_hex(record)),
		"eye": Color.html(PortraitRamp.EYES[eye]),
		"wear": PersonWear.colour(record),
	}


## What shows on the face, each 0 to 1: "folds" of age, "stubble", "freckles", the "crease" of the
## lids, the colour of the "lips" and the "flush" of cheeks, nose and ears.
static func marks(record: Dictionary) -> Dictionary[String, float]:
	var age: String = record.get("age", "adult")
	var is_woman: bool = _sex(record) == "female"
	var beard: Dictionary[String, float] = {"stubble": 0.42, "beard": 0.6}
	return {
		"folds": 0.36 if age == "older" else (0.0 if age == "young" else 0.05),
		"stubble": beard.get(str(record.get("facial_hair")), 0.0),
		"freckles": PersonAncestry.freckles(record),
		"crease": PersonAncestry.crease(record),
		"lips": 0.72 if is_woman else 0.42,
		"flush": 0.5 if is_woman else 0.34,
	}


static func _add(out: Dictionary[String, float], shape: String, much: float) -> void:
	out[shape] = out.get(shape, 0.0) + much


## What the record does not name: a man's brow, the face of the person's peoples and small
## differences, all from the person's own seed.
static func _add_own(out: Dictionary[String, float], record: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = own_seed(record)
	if _sex(record) == "male":
		_add(out, "face_brow", rng.randf_range(0.2, 0.9))
	var family: Dictionary[String, float] = PersonAncestry.shapes(record)
	for shape: String in family:
		_add(out, shape, family[shape])
	_add(out, "face_cheeks", rng.randf_range(-0.3, 0.4))
	_add(out, "nose_hooked", rng.randf_range(-0.3, 0.3))


static func _hair_pieces(record: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var style: String = _hair(record)
	if not style in SCALP:
		out.append("hair_%s" % style)
	var brows: Array = BROWS.get(record.get("brows"), BROWS["straight"])
	out.append("brows_%s" % brows[own_seed(record) / 7 % brows.size()])
	out.append("lashes")
	if record.get("facial_hair") in ["moustache", "beard"]:
		out.append("beard_%s" % record.get("facial_hair"))
	return out


static func _sex(record: Dictionary) -> String:
	return "female" if record.get("sex") == "female" else "male"


## A woman's curls also hang round her neck, her cropped hair is longer on top, and some women's
## long hair ends at the chin.
static func _hair(record: Dictionary) -> String:
	var style: String = record.get("hair", "side")
	if _sex(record) == "male":
		return style
	if style == "long" and own_seed(record) % 3 == 0:
		return "bob"
	return {"curly": "curls", "military": "crop"}.get(style, style)


static func _cut(record: Dictionary) -> Array:
	return CUTS.get(str(record.get("variant", "")), DEFAULT_CUT)
