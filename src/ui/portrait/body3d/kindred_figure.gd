class_name KindredFigure
extends RefCounted
## The Kindred in 3D: people like us, so they are the staff's figures ([PersonLook]) in a plain
## tunic, and what they wear over it are pieces of art/3d/aliens/kindred_<sex>.glb, which lie on
## the staff's cloth and follow its shapes. The colours are the drawing's ([KindredGarb]).
## Bible: docs/content/portraits.md ("Other peoples")

const FIELD: String = "kindred"
## What each role wears; a piece's name begins with its material.
const PIECES: Dictionary[String, Array] = {
	"weaver": ["weave_shawl", "metal_pin", "amber_pin"],
	"carter": ["kerchief_neck", "leather_straps"],
	"elder": ["weave_shawl", "wool_collar", "metal_pin", "amber_pin"],
}
## What everybody wears whose body is seen.
const WHOLE: Array[String] = ["leather_belt", "metal_buckle"]
const TROUSERS := "#3e362c"
const LACES := "#c8b48c"
const LEATHER := "#4a3424"
## Deeper than drawn, because the lamps shine in it.
const AMBER := "#a85a0c"
const BRONZE := "#8a6236"


## True for a [param record] of the Kindred.
static func has(record: Dictionary) -> bool:
	return record.get("field") == FIELD


## The model of [param record]'s clothes at the level of detail [param detail] ([PersonLook]).
static func model_path(record: Dictionary, detail: String) -> String:
	var sex: String = "female" if record.get("sex") == "female" else "male"
	return "%skindred_%s%s.glb" % [AlienFigure.FOLDER, sex, detail]


## The pieces of [param record]'s clothes at the level of detail [param detail], by the material
## they take.
static func pieces(record: Dictionary, detail: String) -> Dictionary[String, Array]:
	var names: Array = []
	names.append_array(PIECES[_role(record)])
	if detail != PersonLook.NEAR:
		names.append_array(WHOLE)
	return AlienFigure.by_material(names)


static func _role(record: Dictionary) -> String:
	var role: String = str(record.get("variant", ""))
	return role if PIECES.has(role) else "weaver"


## The tunic's colours, as [method PersonLook.cloth_colours].
static func cloth_colours(record: Dictionary) -> Dictionary[String, Color]:
	var kind: int = KindredGarb.kind_of(record)
	return {
		"top": Color.html(KindredGarb.TUNICS[kind]),
		"legs": Color.html(TROUSERS),
		"accent": Color.html(KindredGarb.SHAWLS[kind]),
		"second": Color.html(LACES),
		"leather": Color.html(LEATHER),
	}


## The stuff and the inks of the clothes of [param material], as [AlienInks] takes them.
static func look(material: String, record: Dictionary) -> Array:
	var kind: int = KindredGarb.kind_of(record)
	var threads: Array[String] = KindredGarb.THREADS
	match material:
		"weave":
			return [
				"weave",
				[KindredGarb.SHAWLS[kind], threads[kind], threads[(kind + 1) % threads.size()]]
			]
		"kerchief":
			return ["cloth", [KindredGarb.SHAWLS[kind]]]
		"wool":
			return ["wool", [KindredGarb.WOOL]]
		"leather":
			return ["leather", [LEATHER]]
		"amber":
			return ["amber", [AMBER]]
	return ["metal", [BRONZE]]
