class_name AlienInks
extends RefCounted
## The materials of another people's 3D figure: the colours of the drawn portraits ([UshenPortrait],
## [OruPortrait], [OssarPortrait]) for the same traits, and how each stuff takes the light.
## Bible: docs/content/portraits.md ("Other peoples")

const HALL: Shader = preload("res://src/ui/portrait/body3d/alien_hall.gdshader")
const STUDIO: Shader = preload("res://src/ui/portrait/body3d/alien_studio.gdshader")
const HALL_EYE: Shader = preload("res://src/ui/portrait/body3d/alien_eye_hall.gdshader")
const STUDIO_EYE: Shader = preload("res://src/ui/portrait/body3d/alien_eye_studio.gdshader")
## How each stuff takes the light: the shaders' numbers, and its grain.
const STUFFS: Dictionary[String, Dictionary] = {
	"bark": {"grain": "bark", "grain_size": 3.4, "grain_deep": 0.9, "shine": 0.25, "soft": 0.6},
	"cloth": {"grain": "cloth", "grain_size": 6.0, "grain_deep": 0.45, "shine": 0.05, "soft": 0.5},
	"hide": {"grain": "hide", "grain_size": 3.6, "grain_deep": 0.35, "shine": 1.0, "soft": 0.9},
	"fin": {"grain": "hide", "grain_size": 5.0, "grain_deep": 0.3, "shine": 0.8, "soft": 1.2},
	"dry": {"grain": "dry", "grain_size": 5.0, "grain_deep": 0.5, "shine": 0.35, "soft": 0.7},
	"bone":
	{
		"grain": "dry",
		"grain_size": 5.0,
		"grain_deep": 0.4,
		"grain_light": 0.7,
		"glow": 0.14,
		"shine": 0.7,
		"soft": 0.7
	},
	"bead": {"grain": "", "shine": 1.0, "soft": 0.6},
	"leather": {"grain": "hide", "grain_size": 6.0, "grain_deep": 0.5, "shine": 0.4, "soft": 0.5},
	"metal": {"grain": "metal", "grain_size": 4.0, "grain_deep": 0.35, "shine": 0.9, "metal": 1.0},
	"clay": {"grain": "dry", "grain_size": 5.0, "grain_deep": 0.4, "shine": 0.4, "soft": 0.5},
	"wool": {"grain": "cloth", "grain_size": 4.0, "grain_deep": 0.8, "shine": 0.0, "soft": 0.8},
	"weave":
	{
		"grain": "cloth",
		"grain_size": 4.0,
		"grain_deep": 0.8,
		"shine": 0.0,
		"soft": 0.8,
		"woven": 1.0
	},
	"amber": {"grain": "", "glow": 0.0, "shine": 0.9, "soft": 1.0},
	"glow": {"grain": "", "glow": 0.75, "shine": 0.0},
}
const CLAY := "#8a5638"
const FLAME := "#ffb042"
const FLAME_TIP := "#ffeeb2"
## Bone and bronze are lighter and less red here than drawn, because the lamps and what the metal
## mirrors come on top.
const BONE := "#ffe3a6"
const BRONZE := "#84683e"
const HOLLOW := "#241a16"


## The material of the pieces of [param kind] of [param record]'s figure at the level of detail
## [param detail] ([PersonLook]).
static func material(kind: String, record: Dictionary, detail: String) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	var is_near: bool = detail == PersonLook.NEAR
	if kind == "eyes":
		made.shader = STUDIO_EYE if is_near else HALL_EYE
		_set_all(made, _eyes(record))
		return made
	made.shader = STUDIO if is_near else HALL
	var look: Array = _look(kind, record)
	var stuff: Dictionary = STUFFS[look[0]]
	_set_all(made, stuff)
	if stuff["grain"] != "":
		made.set_shader_parameter(
			&"grain", PersonPaints.of(AlienFigure.FOLDER + "grain_%s.png" % stuff["grain"])
		)
	var inks: Array = look[1]
	for i: int in inks.size():
		var name: String = ["ink", "ink_two", "ink_three", "ink_four"][i]
		made.set_shader_parameter(StringName(name), Color.html(str(inks[i])))
	return made


## The paths of every grain.
static func grain_paths() -> Array[String]:
	var out: Array[String] = []
	for stuff: Dictionary in STUFFS.values():
		var path: String = AlienFigure.FOLDER + "grain_%s.png" % stuff["grain"]
		if stuff["grain"] != "" and not path in out:
			out.append(path)
	return out


static func _set_all(made: ShaderMaterial, numbers: Dictionary) -> void:
	for key: String in numbers:
		if key != "grain":
			made.set_shader_parameter(StringName(key), numbers[key])


static func _of(options: Array[String], record: Dictionary, key: String) -> String:
	return options[int(str(record.get(key, 0))) % options.size()]


## The stuff and the inks of [param kind].
static func _look(kind: String, record: Dictionary) -> Array:
	if KindredFigure.has(record):
		return KindredFigure.look(kind, record)
	match str(record["people"]):
		"ushen":
			return _ushen(kind, record)
		"oru":
			return _oru(kind, record)
		"ossar":
			return _ossar(kind, record)
	return ["cloth", ["#808080"]]


static func _ushen(kind: String, record: Dictionary) -> Array:
	var robe: String = _of(UshenPortrait.ROBES, record, "robe")
	var trim: String = _of(UshenPortrait.TRIMS, record, "veil")
	match kind:
		"skin":
			return [
				"bark", [_of(UshenPortrait.BARKS, record, "bark"), UshenPortrait.LICHEN, HOLLOW]
			]
		"veil":
			return ["cloth", [_of(UshenPortrait.VEILS, record, "veil"), trim]]
		"cord":
			return ["cloth", [trim]]
		"clay":
			return ["clay", [CLAY]]
		"glow":
			return ["glow", [FLAME, FLAME_TIP]]
	return ["cloth", [robe, trim]]


## Dark marks lie on the hide: blotches, stripes or both.
static func _oru(kind: String, record: Dictionary) -> Array:
	var hide: String = _of(OruPortrait.HIDES, record, "hide")
	var dark: String = _darker(hide, 0.45)
	var fin: String = _of(OruPortrait.FINS, record, "hide")
	var first: int = int(str(record.get("coat", 0))) + int(str(record.get("hide", 0)))
	var patches: Array[String] = OruPortrait.PATCHES
	match kind:
		"skin":
			var marks: int = int(str(record.get("marks", 0)))
			var belly: String = _of(OruPortrait.BELLIES, record, "hide")
			return [
				"hide", [hide, belly, hide if marks == 1 else dark, hide if marks == 0 else dark]
			]
		"fin":
			return ["fin", [fin, _lighter(fin, 0.3), _darker(fin, 0.4)]]
		"gold":
			return ["metal", [OruPortrait.GOLD]]
		"beads":
			return ["bead", ["#d8cfb8", "#a83c30", "#3f8a8a", OruPortrait.GOLD]]
		"sash":
			return ["cloth", [patches[(first + 2) % patches.size()]]]
		"leather":
			return ["leather", ["#50382c"]]
	return [
		"cloth",
		[
			_of(OruPortrait.COATS, record, "coat"),
			patches[first % patches.size()],
			patches[(first + 1) % patches.size()],
			"#e2d6b4"
		]
	]


static func _ossar(kind: String, record: Dictionary) -> Array:
	var hide: String = _of(OssarPortrait.HIDES, record, "hide")
	match kind:
		"skin":
			return ["dry", [hide, _lighter(hide, 0.2), HOLLOW]]
		"bone":
			return ["bone", [BONE, _darker(BONE, 0.3)]]
		"stole":
			return ["cloth", [OssarPortrait.BONE, HOLLOW, "#5a4630", OssarPortrait.GOLD]]
		"metal":
			return ["metal", [BRONZE, HOLLOW, OssarPortrait.GOLD]]
		"gold":
			return ["metal", [OssarPortrait.GOLD]]
	return ["cloth", [_of(OssarPortrait.ROBES, record, "robe"), HOLLOW, OssarPortrait.GOLD]]


static func _darker(hex: String, by: float) -> String:
	return Color.html(hex).darkened(by).to_html(false)


static func _lighter(hex: String, by: float) -> String:
	return Color.html(hex).lightened(by).to_html(false)


static func _eyes(record: Dictionary) -> Dictionary:
	match str(record["people"]):
		"oru":
			return {
				"iris": Color.html(_of(OruPortrait.EYES, record, "eye")),
				"white": Color.html("#1d1a18"),
				"pupil": Vector2(0.62, 0.30),
			}
		"ossar":
			return {
				"iris": Color.html(_of(OssarPortrait.EYES, record, "eye")).darkened(0.25),
				"white": Color.html("#15100c"),
				"pupil": Vector2(0.001, 0.001),
				"glow": 0.35,
			}
	return {
		"iris": Color.html(_of(UshenPortrait.EYES, record, "eye")),
		"white": Color.html(HOLLOW),
		"pupil": Vector2(0.74, 0.74),
	}
