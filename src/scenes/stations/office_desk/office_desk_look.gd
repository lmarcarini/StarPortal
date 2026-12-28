class_name OfficeDeskLook
extends RefCounted
## The surfaces of the director's desk (OfficeDesk3D), made in code and shared by name: walnut,
## brass, painted steel, leather, cork, paper, the lamp's green glass and the star globe, and the
## materials that show a picture or the pointer's light.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

const _DESK: String = "res://art/ui/desk/%s_Color.jpg"
const _PBR: String = "res://art/3d/textures/%s_%s.jpg"
const _SHADE: Texture2D = preload("res://art/3d/office/desk_shade.png")

## The light of the lamp's tube, and how much of it the green glass lets through.
const BULB: Color = Color(1.0, 0.86, 0.58)
const GLASS: Color = Color(0.01, 0.25, 0.11)

## Colour, metal and roughness of each plain surface by its name in the model.
static var _looks: Dictionary[String, Array] = {
	"DeskRib": [Color(0.13, 0.175, 0.16), 0.2, 0.6],
	"DeskBrass": [Color(0.86, 0.6, 0.25), 0.85, 0.32],
	"DeskChrome": [Color(0.72, 0.72, 0.7), 0.85, 0.25],
	"DeskRed": [Color(0.52, 0.02, 0.015), 0.0, 0.2],
	"DeskBlack": [Color(0.025, 0.025, 0.028), 0.0, 0.4],
	"DeskBone": [Color(0.80, 0.75, 0.62), 0.0, 0.4],
	"DeskPin": [Color(0.6, 0.03, 0.02), 0.0, 0.25],
	"DeskPages": [Color(0.72, 0.65, 0.5), 0.0, 0.95],
	"DeskWhite": [Color(0.86, 0.85, 0.8), 0.0, 0.5],
	"DeskFelt": [Color(0.16, 0.055, 0.04), 0.0, 1.0],
	"DeskBlue": [Color(0.16, 0.36, 0.52), 0.0, 0.8],
	"DeskOrange": [Color(0.72, 0.28, 0.07), 0.0, 0.8],
	"DeskGreen": [Color(0.2, 0.4, 0.16), 0.0, 0.8],
	"DeskViolet": [Color(0.36, 0.22, 0.5), 0.0, 0.8],
	"DeskCrimson": [Color(0.5, 0.06, 0.05), 0.0, 0.7],
}
## Tint, metal, roughness, texture and its repeats a unit, of each textured surface.
static var _grains: Dictionary[String, Array] = {
	"DeskTopWood": [Color(1.25, 1.02, 0.9), 0.0, 0.42, "Wood027", 0.09],
	"DeskWood": [Color(1.7, 1.3, 1.1), 0.0, 0.4, "Wood027", 0.16],
	"DeskCork": [Color(1.0, 0.92, 0.84), 0.0, 1.0, "Cork004", 0.2],
	"DeskSteel": [Color(0.44, 0.52, 0.45), 0.2, 0.5, "Metal054A", 0.3],
	"DeskLeather": [Color(1.35, 0.85, 0.75), 0.0, 0.55, "Leather030", 0.35],
	"DeskCloth": [Color(0.55, 0.75, 1.9), 0.0, 0.6, "Leather030", 0.5],
	"DeskPaper": [Color(0.86, 0.83, 0.74), 0.0, 0.95, "Paper006", 0.3],
	"DeskManila": [Color(0.78, 0.62, 0.36), 0.0, 0.9, "Paper006", 0.3],
}
static var _made: Dictionary[String, Material] = {}


## The material for the surface called [param key], or null for a page the game draws on.
static func surface(key: String) -> Material:
	if _made.has(key):
		return _made[key]
	var made: Material = null
	if _looks.has(key):
		made = _plain(_looks[key])
	elif _grains.has(key):
		made = _grained(_grains[key])
	elif key == "DeskWall":
		made = _wall()
	elif key == "DeskGlobe":
		made = _globe()
	if key == "DeskTopWood":
		_shade(made as StandardMaterial3D)
	_made[key] = made
	return made


## The lamp's green glass, lit from within while the lamp is on.
static func glass() -> StandardMaterial3D:
	var made: StandardMaterial3D = _plain([GLASS, 0.0, 0.12])
	made.emission_enabled = true
	made.emission = Color(0.03, 0.42, 0.16)
	return made


## The lamp's tube.
static func bulb() -> StandardMaterial3D:
	var made: StandardMaterial3D = _plain([BULB, 0.0, 0.3])
	made.emission_enabled = true
	made.emission = BULB
	return made


## A sheet showing [param picture].
static func page(picture: Texture2D) -> StandardMaterial3D:
	var made: StandardMaterial3D = _plain([Color(0.84, 0.84, 0.84), 0.0, 0.85])
	made.albedo_texture = picture
	made.metallic_specular = 0.2
	return made


## The warm light laid over a thing under the pointer; black adds nothing.
static func glow() -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	made.albedo_color = Color.BLACK
	return made


static func _plain(look: Array) -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.albedo_color = look[0]
	made.metallic = look[1]
	made.roughness = look[2]
	return made


static func _grained(look: Array) -> StandardMaterial3D:
	var made: StandardMaterial3D = _plain(look)
	var file: String = look[3]
	var repeats: float = look[4]
	made.albedo_texture = load(_DESK % file)
	made.uv1_scale = Vector3.ONE * repeats
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return made


## Lays the baked shade of what stands on the desk over its wood, by the top's second UV.
static func _shade(top: StandardMaterial3D) -> void:
	top.ao_enabled = true
	top.ao_texture = _SHADE
	top.ao_on_uv2 = true
	top.ao_light_affect = 0.75


## The room's painted steel panels.
static func _wall() -> StandardMaterial3D:
	return _worn(
		[Color(0.17, 0.225, 0.205), 0.0, 1.0], "PaintedMetal004/PaintedMetal004_1K-JPG", 0.12
	)


static func _worn(look: Array, file: String, repeats: float) -> StandardMaterial3D:
	var made: StandardMaterial3D = _plain(look)
	made.metallic_specular = 0.2
	made.normal_enabled = true
	made.normal_texture = load(_PBR % [file, "NormalGL"])
	made.normal_scale = 0.18
	made.roughness_texture = load(_PBR % [file, "Roughness"])
	made.uv1_scale = Vector3.ONE * repeats
	return made


static func _globe() -> StandardMaterial3D:
	var made: StandardMaterial3D = _plain([Color.WHITE, 0.0, 0.32])
	made.albedo_texture = load("res://art/3d/office/star_globe.png")
	return made
