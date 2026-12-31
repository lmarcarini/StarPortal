class_name AlienFigure
extends RefCounted
## What the 3D figure of somebody of another people is put together from, read off the record of
## [AlienLook]: which pieces of art/3d/aliens/<people>.glb, which movements, how large, and how a
## portrait frames them. The colours are [AlienInks]'. Rules only: [PersonMesh] builds the mesh and
## [StaffBody3D] shows it, as for the staff.
## Bible: docs/content/portraits.md ("Other peoples")

const FOLDER: String = "res://art/3d/aliens/"
## The pieces everybody of a people has, those of each role, and those each value of a trait
## picks. A piece's name begins with its material.
const PIECES: Dictionary[String, Array] = {
	"ushen":
	[
		"skin_feet",
		"cloth_robe",
		"cloth_mantle",
		"cloth_sleeves",
		"veil_wrap",
		"veil_kerchief",
		"cord",
		"eyes"
	],
	"oru":
	[
		"skin_head",
		"skin_hands",
		"skin_feet",
		"cloth_coat",
		"cloth_sleeves",
		"sash",
		"leather_pouch",
		"beads_0",
		"eyes"
	],
	"ossar":
	[
		"skin_head",
		"skin_hands",
		"cloth_robe",
		"cloth_sleeves",
		"stole",
		"metal_collar",
		"metal_girdle",
		"metal_bracers",
		"metal_boots",
		"eyes"
	],
}
const BY_ROLE: Dictionary[String, Dictionary] = {
	"ushen":
	{
		"tender": ["skin_hands"],
		"lampbearer": ["skin_hand_lamp", "clay_lamp", "glow_flame"],
		"elder": ["skin_hands", "skin_head_high"],
	},
	"oru":
	{
		"trader": ["skin_whiskers", "beads_1"],
		"boatman": [],
		"matriarch": ["skin_whiskers", "beads_1", "beads_2", "gold_coins"],
	},
	"ossar":
	{
		"acolyte": ["cloth_hood", "cloth_cape"],
		"warden": ["metal_shoulders", "metal_halo"],
		"envoy": ["metal_shoulders", "metal_mitre", "gold_chains"],
	},
}
const BY_TRAIT: Dictionary[String, Dictionary] = {
	"ushen": {"crown": ["skin_head_low", "skin_head_mid", "skin_head_mid"]},
	"oru": {"fin": ["fin_0", "fin_1", "fin_2"]},
	"ossar": {"crest": ["bone_0", "bone_1", "bone_2"]},
}
## The roles that a trait's piece is not for, because they have their own.
const OWN_HEAD: Dictionary[String, Array] = {"ushen": ["elder"]}
## The roles whose right hand holds something up.
const HOLDING: Array[String] = ["lampbearer"]
## How wide each value of "width" is, and how much taller an own seed can make somebody.
const WIDTHS: Array[float] = [0.95, 1.0, 1.06]
const TALLER: float = 0.03
## A portrait's middle and its height, in metres of the model.
const VIEWS: Dictionary[String, Vector2] = {
	"ushen": Vector2(1.80, 0.72),
	"oru": Vector2(1.29, 0.74),
	"ossar": Vector2(1.785, 0.66),
}


## True for a [param record] of another people that there is a figure of.
static func has(record: Dictionary) -> bool:
	return PIECES.has(str(record.get("people", "")))


## The model of [param record]'s people at the level of detail [param detail] ([PersonLook]).
static func model_path(record: Dictionary, detail: String) -> String:
	return "%s%s%s.glb" % [FOLDER, record["people"], detail]


## The pieces of [param record]'s figure by the material they take.
static func pieces(record: Dictionary) -> Dictionary[String, Array]:
	var people: String = record["people"]
	var role: String = record.get("role", "")
	var names: Array = PIECES[people].duplicate()
	var own: Array = BY_ROLE[people].get(role, [])
	names.append_array(own)
	if not role in OWN_HEAD.get(people, []):
		for key: String in BY_TRAIT[people]:
			var options: Array = BY_TRAIT[people][key]
			names.append(options[int(str(record.get(key, 0))) % options.size()])
	if people == "oru":
		names.append("gold_%s" % names[-1])
	return by_material(names)


## The pieces [param names] by the material they take, the first word of each.
static func by_material(names: Array) -> Dictionary[String, Array]:
	var out: Dictionary[String, Array] = {}
	for piece: String in names:
		var kind: String = piece.get_slice("_", 0)
		if not out.has(kind):
			out[kind] = []
		out[kind].append(piece)
	return out


## The movement of the model that [param record]'s figure plays for [param cycle], one of
## [constant StaffBody3D.CYCLES]; other peoples only stand and walk.
static func movement(record: Dictionary, cycle: StringName) -> StringName:
	var wanted: String = "walk" if cycle == &"walk" else "idle"
	return StringName(wanted + ("_held" if record.get("role") in HOLDING else ""))


## The figure's scale: width and height.
static func scale(record: Dictionary) -> Vector3:
	var tall: float = 1.0 + (float(PersonLook.own_seed(record) % 101) / 50.0 - 1.0) * TALLER
	var wide: float = tall * WIDTHS[int(str(record.get("width", 1))) % WIDTHS.size()]
	return Vector3(wide, tall, wide)


## The height of the middle of [param record]'s portrait over the ground, and the metres it shows.
static func view(record: Dictionary) -> Vector2:
	return VIEWS[str(record["people"])] * Vector2(scale(record).y, 1.0)
