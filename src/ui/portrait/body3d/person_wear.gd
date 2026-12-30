class_name PersonWear
extends RefCounted
## What makes one person's glasses, eyepatch, scar or moles their own (trial,
## 2026-12-30). The record names only the kind; the frame, the colour, the scar and the side of the
## face come from the person's own seed, so they never change. The shapes
## are tools/people/wear.py's and scars.py's.
## Bible: docs/content/portraits.md

const BLACK := "#1c1d20"
const TORTOISE := "#4a2612"
const GOLD := "#9a7230"
const SILVER := "#80868c"
const NAVY := "#1a2540"
const WINE := "#4a121b"
const GREEN := "#1d3328"
const LEATHER := "#35200f"
const GAUZE := "#c9c3b4"
## The frames, each with the colours it is made in.
const GLASSES: Dictionary[String, Array] = {
	"square": [BLACK, SILVER, TORTOISE, NAVY],
	"round": [GOLD, SILVER, BLACK],
	"aviator": [GOLD, SILVER],
	"browline": [BLACK, TORTOISE, WINE],
	"cat": [WINE, BLACK, TORTOISE, NAVY],
	"thick": [BLACK, TORTOISE, NAVY, GREEN],
}
## Frames that only women, and only men, are given.
const HERS: Array[String] = ["cat"]
const HIS: Array[String] = ["browline"]
## The eyepatches, in the same way.
const PATCHES: Dictionary[String, Array] = {
	"round": [BLACK, LEATHER], "shield": [BLACK, LEATHER, NAVY], "pad": [GAUZE]
}
## The scars: which layer of the paint face_*_d.png each is in, and which half of the face.
const SCARS: Dictionary[String, Vector2i] = {
	"stitched": Vector2i(0, 1),
	"eye": Vector2i(0, -1),
	"claws": Vector2i(1, 1),
	"brow": Vector2i(1, -1),
	"lip": Vector2i(2, 1),
	"crescent": Vector2i(2, -1),
}
## Where a mole may be, seen from the front in metres from the middle of the eyes' height (as in
## tools/people): on the cheeks, beside the nose, over the lip, on the chin, the
## temple and the brow.
const MOLES: Array[Vector2] = [
	Vector2(0.052, -0.045),
	Vector2(0.066, -0.062),
	Vector2(0.030, -0.040),
	Vector2(0.026, -0.082),
	Vector2(0.024, -0.128),
	Vector2(0.078, 0.012),
	Vector2(0.030, 0.062),
	Vector2(0.060, -0.085),
]
## How many of 100 people have no mole, one, two and three.
const MOLES_CHANCES: Array[int] = [72, 18, 7, 3]
## Those that a beard does not cover.
const HIGH_SCARS: Array[String] = ["eye", "claws", "brow"]


## The piece of the model that [param record]'s person wears on the face, or "".
static func piece(record: Dictionary) -> String:
	match record.get("accessory"):
		"glasses":
			return "wear_glasses_%s" % _own(record, frames(record), 11)
		"patch":
			return "wear_patch_%s" % _own(record, PATCHES.keys(), 11)
	return ""


## The frames [param record]'s person may have.
static func frames(record: Dictionary) -> Array:
	var others: Array[String] = HIS if record.get("sex") == "female" else HERS
	return GLASSES.keys().filter(func(frame: String) -> bool: return not frame in others)


## The colour of what [param record]'s person wears on the face.
static func colour(record: Dictionary) -> Color:
	var made: Dictionary[String, Array] = PATCHES if record.get("accessory") == "patch" else GLASSES
	var colours: Array = made.get(piece(record).get_slice("_", 2), [BLACK])
	return Color.html(str(_own(record, colours, 23)))


## True for a person whose scar is, or whose eyepatch sits, on the right side of the face.
static func is_on_right(record: Dictionary) -> bool:
	return _own(record, [true, false], 37) == true


## The scar of [param record]'s person, one of [constant SCARS], or "".
static func scar(record: Dictionary) -> String:
	if record.get("accessory") != "scar":
		return ""
	var bearded: bool = record.get("facial_hair") in ["beard", "stubble", "moustache"]
	return str(_own(record, HIGH_SCARS if bearded else SCARS.keys(), 11))


## Puts [param record]'s moles and scar on the skin [param made].
static func mark(made: ShaderMaterial, record: Dictionary) -> void:
	var spots: PackedVector3Array = moles(record)
	made.set_shader_parameter(&"mole_count", spots.size())
	if not spots.is_empty():
		spots.resize(3)
		made.set_shader_parameter(&"moles", spots)
	var name: String = scar(record)
	if name.is_empty():
		return
	var where: Vector2i = SCARS[name]
	var layer := Vector3.ZERO
	layer[where.x] = 1.0
	made.set_shader_parameter(&"scar_layer", layer)
	made.set_shader_parameter(&"scar_half", float(where.y))
	# The paint's right half is the person's left.
	var turns: bool = is_on_right(record) == (where.y > 0)
	made.set_shader_parameter(&"scar_turned", 1.0 if turns else 0.0)


## The moles of [param record]'s person on the face: across, up and half its width, in metres.
static func moles(record: Dictionary) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([PersonLook.own_seed(record), 41])
	var places: Array[Vector2] = MOLES.duplicate()
	var out := PackedVector3Array()
	for index: int in rng.rand_weighted(PackedFloat32Array(MOLES_CHANCES)):
		var place: Vector2 = places.pop_at(rng.randi_range(0, places.size() - 1))
		place += Vector2(rng.randf_range(-0.005, 0.005), rng.randf_range(-0.005, 0.005))
		place.x *= 1.0 if rng.randf() < 0.5 else -1.0
		out.append(Vector3(place.x, place.y, rng.randf_range(0.0011, 0.0022)))
	return out


## One of [param options], always the same for one person and one [param salt].
static func _own(record: Dictionary, options: Array, salt: int) -> Variant:
	return options[absi(hash([PersonLook.own_seed(record), salt])) % options.size()]
