class_name PortalConsoleLook
extends RefCounted
## The surfaces of the portal console's model (PortalConsole3D), made in code and shared by name:
## worn steel, bronze, bakelite, coloured keys, hazard paint, the clear guard, and the materials
## that light up (lamps, picture tubes, the glow over a part under the pointer).
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

const _WEAR: String = "res://art/3d/textures/PaintedMetal004/PaintedMetal004_1K-JPG_%s.jpg"
const _HAZARD: ShaderMaterial = preload(
	"res://src/scenes/stations/drone_station/station_hazard.tres"
)
## The surfaces that show worn paint.
const _WORN: Array[String] = ["ConsoleBody", "ConsolePlate", "ConsoleBronze", "ConsoleSteel"]

## Colour, metal and roughness of each plain surface by its name in the model.
static var _looks: Dictionary[String, Array] = {
	"ConsoleBody": [Color(0.245, 0.25, 0.265), 0.15, 1.0],
	"ConsolePlate": [Color(0.115, 0.12, 0.13), 0.1, 0.7],
	"ConsoleBronze": [Color(0.58, 0.42, 0.21), 0.6, 0.7],
	"ConsoleSteel": [Color(0.24, 0.245, 0.25), 0.5, 0.7],
	"ConsoleBlack": [Color(0.02, 0.02, 0.022), 0.0, 0.5],
	"ConsoleBone": [Color(0.40, 0.355, 0.265), 0.0, 0.55],
	"ConsoleRed": [Color(0.5, 0.05, 0.03), 0.0, 0.4],
	"ConsoleAmber": [Color(0.8, 0.4, 0.07), 0.0, 0.4],
	"ConsoleGreen": [Color(0.09, 0.42, 0.16), 0.0, 0.4],
	"ConsoleButton": [Color(0.72, 0.03, 0.02), 0.0, 0.22],
}
static var _made: Dictionary[String, Material] = {}


## The material for the surface called [param key], or null for one the console lights itself.
static func surface(key: String) -> Material:
	if _made.has(key):
		return _made[key]
	var made: Material = null
	if key == "ConsoleHazard":
		made = _hazard()
	elif key == "ConsoleGlass":
		made = _glass()
	elif _looks.has(key):
		made = _plain(key)
	_made[key] = made
	return made


## A lamp's glass, dark until lit.
static func lamp() -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.emission_enabled = true
	made.roughness = 0.2
	return made


## A picture tube showing [param picture].
static func tube(picture: Texture2D) -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.albedo_color = Color(0.01, 0.02, 0.015)
	made.roughness = 0.12
	made.metallic_specular = 0.12
	made.emission_enabled = true
	made.emission = Color.BLACK
	made.emission_texture = picture
	return made


## A see-through pane showing [param picture] by its own light (the plasma in its jar).
static func pane(picture: Texture2D) -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	made.albedo_texture = picture
	return made


## The warm light laid over a part under the pointer; black adds nothing.
static func glow() -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	made.albedo_color = Color.BLACK
	return made


static func _plain(key: String) -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.albedo_color = _looks[key][0]
	made.metallic = _looks[key][1]
	made.roughness = _looks[key][2]
	if key in _WORN:
		made.normal_enabled = true
		made.normal_texture = load(_WEAR % "NormalGL")
		made.normal_scale = 0.5
		made.roughness_texture = load(_WEAR % "Roughness")
		made.uv1_scale = Vector3(2.2, 2.2, 2.2)
	return made


static func _glass() -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	made.albedo_color = Color(0.75, 0.88, 1.0, 0.13)
	made.roughness = 0.04
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	return made


## The hall's hazard paint with stripes narrow enough for the console's small plates.
static func _hazard() -> ShaderMaterial:
	var made: ShaderMaterial = _HAZARD.duplicate() as ShaderMaterial
	made.set_shader_parameter(&"stripes", 17.0)
	return made
