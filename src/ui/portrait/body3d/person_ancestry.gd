class_name PersonAncestry
extends RefCounted
## The face each people tends to have (trial, 2026-12-30): how far the shapes of tools/people/
## faces.py are pushed, the undertone of the skin, and how often it is freckled. These are
## tendencies: every person has them more or less strongly, and one of two peoples has a face from
## between them. The peoples are [AncestryRules]'s.
## Bible: docs/content/portraits.md ("Ancestry")

const SHAPES: Dictionary[String, Dictionary] = {
	"italian":
	{"nose_arch": 0.65, "nose_high": 0.35, "eyes_deep": 0.4, "face_long": 0.35, "lips_full": 0.15},
	"portuguese":
	{"nose_high": 0.35, "nose_arch": 0.25, "eyes_droop": 0.55, "eyes_deep": 0.25, "jaw_wide": 0.25},
	"irish":
	{
		"nose_button": 0.5,
		"mouth_thin": 0.6,
		"face_long": 0.35,
		"jaw_wide": 0.3,
		"eyes_droop": 0.3,
		"cheeks_high": 0.15
	},
	"german":
	{"nose_high": 0.7, "jaw_wide": 0.55, "eyes_deep": 0.45, "face_long": 0.3, "mouth_thin": 0.35},
	"russian":
	{
		"cheeks_high": 0.75,
		"nose_round": 0.45,
		"jaw_wide": 0.35,
		"eyes_almond": 0.25,
		"eyes_deep": 0.2
	},
	"lebanese":
	{
		"nose_arch": 1.0,
		"nose_high": 0.35,
		"eyes_almond": 0.5,
		"eyes_big": 0.35,
		"lips_full": 0.35,
		"eyes_deep": 0.25
	},
	"japanese":
	{
		"eyes_fold": 0.8,
		"nose_low": 0.45,
		"face_long": 0.45,
		"mouth_thin": 0.2,
		"cheeks_high": 0.15,
		"jaw_slim": 0.35
	},
	"chinese":
	{
		"eyes_fold": 0.85,
		"nose_low": 0.75,
		"nose_round": 0.4,
		"cheeks_high": 0.45,
		"face_cheeks": 0.4,
		"lips_full": 0.15
	},
	"korean":
	{"eyes_fold": 1.0, "cheeks_high": 0.8, "nose_low": 0.3, "jaw_wide": 0.35, "face_flat": 0.5},
	"peruvian":
	{
		"nose_arch": 0.95,
		"nose_wide": 0.55,
		"cheeks_high": 0.85,
		"eyes_fold": 0.25,
		"jaw_wide": 0.4,
		"lips_full": 0.25
	},
	"amazonian":
	{
		"eyes_fold": 0.45,
		"nose_low": 0.5,
		"nose_wide": 0.6,
		"nose_round": 0.5,
		"cheeks_high": 0.6,
		"face_cheeks": 0.7,
		"lips_full": 0.45
	},
	"west_african":
	{
		"nose_wide": 1.0,
		"nose_round": 0.7,
		"nose_low": 0.4,
		"lips_full": 1.0,
		"cheeks_high": 0.35,
		"eyes_almond": 0.2
	},
	"indian":
	{
		"eyes_big": 0.6,
		"eyes_deep": 0.4,
		"nose_high": 0.3,
		"nose_round": 0.35,
		"lips_full": 0.45,
		"eyes_droop": 0.2
	},
}
## How strong they are together, and how much one person's differ from another's.
const STRENGTH: float = 1.25
const LEAST: float = 0.75
const MOST: float = 1.2
## What a skin tone is mixed with, and by how much, for the undertone.
const UNDERTONES: Dictionary[String, Array] = {
	"irish": ["#ffd9cc", 0.45],
	"german": ["#fbd2bd", 0.3],
	"russian": ["#f8d3bf", 0.3],
	"portuguese": ["#d9a578", 0.12],
	"italian": ["#d3a06e", 0.18],
	"lebanese": ["#c99a68", 0.2],
	"japanese": ["#f0cfa4", 0.35],
	"chinese": ["#e6bd88", 0.35],
	"korean": ["#f6d8b8", 0.4],
	"peruvian": ["#a8603a", 0.25],
	"amazonian": ["#a65f35", 0.25],
	"indian": ["#94663c", 0.25],
}
## Out of 100, how many are freckled; a people that is not here has 2.
const FRECKLED: Dictionary[String, int] = {
	"irish": 65,
	"german": 25,
	"russian": 22,
	"portuguese": 14,
	"italian": 12,
	"lebanese": 6,
	"korean": 8,
	"chinese": 6,
	"japanese": 6,
}
const FRECKLED_USUAL: int = 2


## How far the peoples of [param record] push each shape, each person a little differently.
static func shapes(record: Dictionary) -> Dictionary[String, float]:
	var rng: RandomNumberGenerator = _own_rng(record, 5)
	var out: Dictionary[String, float] = {}
	for people: String in AncestryRules.peoples(record):
		var face: Dictionary = SHAPES[people]
		for shape: String in face:
			var much: float = (
				float(str(face[shape])) * 0.5 * STRENGTH * rng.randf_range(LEAST, MOST)
			)
			out[shape] = out.get(shape, 0.0) + much
	return out


## How much of the shade over the eyes [param record]'s person shows: a folded lid has no crease.
static func crease(record: Dictionary) -> float:
	var folded: float = 0.0
	for people: String in AncestryRules.peoples(record):
		folded += float(str(SHAPES[people].get("eyes_fold", 0.0))) * 0.5
	return 1.0 - 0.75 * minf(folded, 1.0)


## [param tone], one of the palette, with the undertone of [param record]'s peoples.
static func skin(record: Dictionary, tone: Color) -> Color:
	var out: Color = tone
	for people: String in AncestryRules.peoples(record):
		var under: Array = UNDERTONES.get(people, [])
		if not under.is_empty():
			var aim := Color.html(str(under[0]))
			# Only the hue of it: a darker person stays as dark.
			aim *= clampf(tone.get_luminance() / aim.get_luminance(), 0.0, 1.12)
			out = out.lerp(Color(aim, 1.0), float(str(under[1])) * 0.5)
	return out


## How freckled [param record]'s person is, 0 to 1.
static func freckles(record: Dictionary) -> float:
	var rng: RandomNumberGenerator = _own_rng(record, 6)
	var chance: float = 0.0
	for people: String in AncestryRules.peoples(record):
		chance += FRECKLED.get(people, FRECKLED_USUAL) * 0.5
	if int(str(record.get("skin", 0))) >= 3:
		chance = minf(chance, FRECKLED_USUAL)
	return rng.randf_range(0.45, 1.0) if rng.randf() * 100.0 < chance else 0.0


static func _own_rng(record: Dictionary, salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([PersonLook.own_seed(record), salt])
	return rng
