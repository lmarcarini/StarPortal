class_name PortalConsole3D
extends Node3D
## The portal console as a real panel: the Blender model [constant MODEL] (made by
## tools/gate/build_portal_console.py) hung from the hall's camera, so it stands at the foot of the
## view while the Ring is open, lit by the hall, by the wormhole and by a lamp of its own. Its
## picture tubes show 2D screens (show_picture); its lamps, levers, button and guard are parts the
## portal view moves and lights.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The console's model.
const MODEL: String = "res://art/3d/gate/portal_console.glb"
## The render layer the console alone stands on, so its own lamps leave the hall as it is.
const LAYER: int = 1 << 9
## Picture pixels per metre of screen.
const PIXELS: float = 1000.0
const _WEAR: String = "res://art/3d/textures/PaintedMetal004/PaintedMetal004_1K-JPG_%s.jpg"
## Colour, metal and roughness of each surface by its name in the model.
const LOOKS: Dictionary[String, Array] = {
	"ConsoleBody": [Color(0.25, 0.31, 0.275), 0.1, 0.75],
	"ConsolePlate": [Color(0.15, 0.165, 0.16), 0.1, 0.6],
	"ConsoleBronze": [Color(0.58, 0.42, 0.21), 0.6, 0.4],
	"ConsoleSteel": [Color(0.24, 0.245, 0.24), 0.5, 0.42],
	"ConsoleBlack": [Color(0.02, 0.02, 0.022), 0.0, 0.5],
	"ConsoleBone": [Color(0.40, 0.355, 0.265), 0.0, 0.55],
	"ConsoleRed": [Color(0.5, 0.05, 0.03), 0.0, 0.4],
	"ConsoleAmber": [Color(0.9, 0.45, 0.08), 0.0, 0.4],
	"ConsoleGreen": [Color(0.09, 0.42, 0.16), 0.0, 0.4],
	"ConsoleButton": [Color(0.72, 0.03, 0.02), 0.0, 0.22],
}
## The surfaces that show worn paint.
const WORN: Array[String] = ["ConsoleBody", "ConsolePlate", "ConsoleBronze", "ConsoleSteel"]

## The words on the panel by their place in the model, and their height in metres.
const ENGRAVED: Dictionary[String, String] = {
	"LabelComms": "COMMS",
	"LabelWorld": "WORLD",
	"LabelTeam": "TEAM",
	"LabelKeys": "EXPEDITION",
	"LabelMission": "MISSION",
	"LabelCutoff": "HORIZON CUT-OFF",
	"LabelDrone": "DRONE",
	"LabelLaunch": "LAUNCH",
}
const LETTER: float = 0.021

var _model: Node3D = null
var _materials: Dictionary[String, Material] = {}
var _lamps: Dictionary[StringName, StandardMaterial3D] = {}


func _init() -> void:
	name = &"PortalConsole3D"
	_model = (load(MODEL) as PackedScene).instantiate() as Node3D
	add_child(_model)
	for key: String in LOOKS:
		_materials[key] = _painted(key)
	_materials["ConsoleHazard"] = _hazard()
	_materials["ConsoleGlass"] = _glass()
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		_dress(node as MeshInstance3D)
	_add_light(Vector3(0.0, 0.35, -2.9), Color(0.3, 0.62, 1.0), 3.0, 3.4)
	_add_light(Vector3(-0.9, 0.6, -0.9), Color(1.0, 0.82, 0.6), 0.9, 3.4)
	_add_light(Vector3(0.9, 0.6, -0.9), Color(1.0, 0.84, 0.64), 0.7, 3.4)
	for key: String in ENGRAVED:
		_engrave(key)


## The part called [param part] in the model (a lever, the button, its guard), or null.
func part(part_name: String) -> Node3D:
	return _model.find_child(part_name, true, false) as Node3D


## Lights lamp [param lamp] in [param colour], or shows it dark.
func light_lamp(lamp: StringName, colour: Color, on: bool) -> void:
	var glass: StandardMaterial3D = _lamps.get(lamp)
	if glass == null:
		return
	glass.albedo_color = colour.darkened(0.8)
	glass.emission = colour
	glass.emission_energy_multiplier = 0.42 if on else 0.01


## Shows [param region] of [param picture] (a 2D control) on the picture tube [param tube].
func show_picture(tube: String, picture: Control, region: Rect2, scaled: float = 2.0) -> void:
	var glass: MeshInstance3D = part(tube) as MeshInstance3D
	var view: SubViewport = _picture(tube, picture, region, scaled)
	var lit: StandardMaterial3D = StandardMaterial3D.new()
	lit.albedo_color = Color(0.01, 0.02, 0.015)
	lit.roughness = 0.12
	lit.metallic_specular = 0.12
	lit.emission_enabled = true
	lit.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	lit.emission = Color.BLACK
	lit.emission_texture = view.get_texture()
	lit.emission_energy_multiplier = 0.75
	glass.material_override = lit


func _dress(mesh: MeshInstance3D) -> void:
	mesh.layers = LAYER
	mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	for s: int in mesh.mesh.get_surface_count():
		var original: Material = mesh.mesh.surface_get_material(s)
		var key: String = original.resource_name if original != null else ""
		if key == "ConsoleLamp":
			var glass: StandardMaterial3D = StandardMaterial3D.new()
			glass.emission_enabled = true
			glass.roughness = 0.2
			_lamps[mesh.name] = glass
			mesh.set_surface_override_material(s, glass)
			light_lamp(mesh.name, RefPaint.AMBER, false)
		elif _materials.has(key):
			mesh.set_surface_override_material(s, _materials[key])


static func _painted(key: String) -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.albedo_color = LOOKS[key][0]
	made.metallic = LOOKS[key][1]
	made.roughness = LOOKS[key][2]
	if key in WORN:
		made.normal_enabled = true
		made.normal_texture = load(_WEAR % "NormalGL")
		made.normal_scale = 0.5
		made.roughness = 1.0 if key == "ConsoleBody" else 0.7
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


func _add_light(at: Vector3, colour: Color, energy: float, reach: float) -> void:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = at
	lamp.light_color = colour
	lamp.light_energy = energy
	lamp.light_specular = 0.25
	lamp.omni_range = reach
	lamp.light_cull_mask = LAYER
	lamp.light_bake_mode = Light3D.BAKE_DISABLED
	add_child(lamp)


func _picture(tube: String, picture: Control, region: Rect2, scaled: float) -> SubViewport:
	var view: SubViewport = SubViewport.new()
	view.name = tube + "Picture"
	view.size = Vector2i(region.size * scaled)
	view.disable_3d = true
	view.gui_disable_input = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	view.add_child(picture)
	picture.scale = Vector2(scaled, scaled)
	picture.position = -region.position * scaled
	return view


## Writes [param key]'s word flat on the panel at its place.
func _engrave(key: String) -> void:
	var at: Node3D = part(key)
	var word: Label3D = Label3D.new()
	word.text = ENGRAVED[key]
	word.font = RefText.LABEL
	word.font_size = 64
	word.pixel_size = LETTER / 64.0 * (1.7 if key == "LabelMission" else 1.15)
	word.outline_size = 0
	word.shaded = false
	word.modulate = Color(0.12, 0.08, 0.03) if key == "LabelMission" else Color(0.78, 0.72, 0.56)
	word.rotation_degrees.x = -90.0
	word.layers = LAYER
	at.add_child(word)


## Shows [param gauge]'s plasma inside the jar on the board.
func show_plasma(gauge: Control, region: Rect2) -> void:
	var view: SubViewport = _picture("Plasma", gauge, region, 2.0)
	view.transparent_bg = true
	var pane: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.105, 0.105 * region.size.y / region.size.x)
	pane.mesh = quad
	var lit: StandardMaterial3D = StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lit.albedo_texture = view.get_texture()
	pane.material_override = lit
	pane.layers = LAYER
	part("GaugeSeat").add_child(pane)


static func _hazard() -> ShaderMaterial:
	var hall: ShaderMaterial = preload(
		"res://src/scenes/stations/drone_station/station_hazard.tres"
	)
	var made: ShaderMaterial = hall.duplicate() as ShaderMaterial
	made.set_shader_parameter(&"stripes", 17.0)
	return made
