class_name OfficeDesk3D
extends Node3D
## The director's desk as a 3D scene of its own: the Blender model [constant MODEL] (made by
## tools/office/build_office_desk.py) under a banker's lamp, the camera behind the chair, and the
## game's own Ring in small on its stand. Everything the player can click is a thing
## ([constant THINGS]) that warms under the pointer; the sheets ([method show_page]) show what the
## interface draws. DeskStage tells it what to show; it knows no game state.
## One unit is about 6 cm.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## The desk's model.
const MODEL: String = "res://art/3d/office/office_desk.glb"
## What can be clicked, by its empty in the model.
const THINGS: Array[StringName] = [
	&"Board",
	&"Orders",
	&"Ledger",
	&"Photo1",
	&"Photo2",
	&"Photo3",
	&"Files",
	&"Documents",
	&"Personnel",
	&"Log",
	&"Phone",
	&"Globe",
	&"Ring",
]
## The camera behind the chair: where it is, what it looks at, its vertical field in degrees.
const EYE: Vector3 = Vector3(0, 19.2, 17.8)
const LOOK_AT: Vector3 = Vector3(0, 0, -2.5)
const FOV: float = 38.0
## How big the game's Ring stands on the desk.
const RING_SCALE: float = 0.27
## The colour over a thing under the pointer.
const HOT: Color = Color(0.13, 0.075, 0.03)
## Light of the lamp on the desk, of its tube, of the room; and of the emergency lamps.
const LAMP_LIGHT: float = 3.5
const TUBE_LIGHT: float = 4.0
const ROOM_LIGHT: float = 0.5
## Light on the cork board, so its cards read.
const BOARD_LIGHT: float = 1.0
const WARM: Color = Color(1.0, 0.84, 0.62)
const COLD: Color = Color(0.45, 0.65, 1.0)
const RED: Color = Color(1.0, 0.16, 0.08)

var camera := Camera3D.new()

var _model: Node3D = null
var _glows: Dictionary[StringName, StandardMaterial3D] = {}
var _glass: StandardMaterial3D = OfficeDeskLook.glass()
var _bulb: StandardMaterial3D = OfficeDeskLook.bulb()
var _key := SpotLight3D.new()
var _tube := OmniLight3D.new()
var _side := OmniLight3D.new()
var _wall := OmniLight3D.new()
var _room := Environment.new()


func _init() -> void:
	name = &"OfficeDesk3D"
	_model = (load(MODEL) as PackedScene).instantiate() as Node3D
	add_child(_model)
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		_dress(node as MeshInstance3D)
	var ring := RingModel.new()
	ring.scale = Vector3.ONE * RING_SCALE
	part("RingSeat").add_child(ring)
	for id: StringName in THINGS:
		var glow: StandardMaterial3D = OfficeDeskLook.glow()
		_glows[id] = glow
		for mesh: MeshInstance3D in _meshes(id):
			mesh.material_overlay = glow
	camera.fov = FOV
	camera.transform = Transform3D(Basis.IDENTITY, EYE).looking_at(LOOK_AT)
	add_child(camera)
	_add_lights()
	set_blackout(false)


## The part or empty called [param id] in the model, or null.
func part(id: String) -> Node3D:
	return _model.find_child(id, true, false) as Node3D


## Lays the pointer's warm light over thing [param id], from 0 to 1.
func warm(id: StringName, share: float) -> void:
	_glows[id].albedo_color = HOT * share


## Shows [param picture] on the sheet called [param page].
func show_page(page: String, picture: Texture2D) -> void:
	var sheet: MeshInstance3D = part(page) as MeshInstance3D
	sheet.material_override = OfficeDeskLook.page(picture)


## Puts the first [param count] of the parts [param stem]1, [param stem]2… on the desk.
func show_first(stem: String, count: int) -> void:
	var k: int = 1
	while part(stem + str(k)) != null:
		part(stem + str(k)).visible = k <= count
		k += 1


## Switches between the lamp and, in a blackout, the red emergency light.
func set_blackout(on: bool) -> void:
	_key.light_energy = LAMP_LIGHT * (0.3 if on else 1.0)
	_key.light_color = RED if on else WARM
	_tube.light_energy = 0.0 if on else TUBE_LIGHT
	_side.light_color = RED if on else COLD
	_wall.light_color = RED if on else WARM
	_wall.light_energy = BOARD_LIGHT * (0.4 if on else 1.0)
	_glass.emission_energy_multiplier = 0.0 if on else 0.55
	_bulb.emission_energy_multiplier = 0.0 if on else 2.2
	_bulb.albedo_color = OfficeDeskLook.BULB.darkened(0.7 if on else 0.0)
	_room.ambient_light_energy = ROOM_LIGHT * (0.55 if on else 1.0)


## The outline of thing [param id] on a view of [param view] pixels.
func outline_of(id: StringName, view: Vector2) -> PackedVector2Array:
	var dots: PackedVector2Array = []
	var to_eye: Transform3D = camera.transform.affine_inverse()
	var scale_to: float = view.y * 0.5 / tan(deg_to_rad(FOV) * 0.5)
	for mesh: MeshInstance3D in _meshes(id):
		var box: AABB = mesh.get_aabb()
		var place: Transform3D = to_eye * _in_scene(mesh)
		for k: int in 8:
			var at: Vector3 = place * box.get_endpoint(k)
			dots.append(view * 0.5 + Vector2(at.x, -at.y) * scale_to / maxf(-at.z, 0.05))
	return Geometry2D.convex_hull(dots)


## The meshes of thing [param id].
func _meshes(id: StringName) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	var roots: Array[Node3D] = [part(id)]
	if id == &"Ring":
		roots.append(part("RingSeat"))
	for root: Node3D in roots:
		for node: Node in root.find_children("*", "MeshInstance3D", true, false):
			if id != &"Board" or not part("Orders").is_ancestor_of(node):
				found.append(node as MeshInstance3D)
	return found


## Where [param node] stands in this scene, in or out of the tree.
func _in_scene(node: Node3D) -> Transform3D:
	var place: Transform3D = node.transform
	var above: Node3D = node.get_parent() as Node3D
	while above != null and above != self:
		place = above.transform * place
		above = above.get_parent() as Node3D
	return place


func _dress(mesh: MeshInstance3D) -> void:
	mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if mesh.name.begins_with("Page") or mesh.name.begins_with("Lamp"):
		# the card under a sheet casts for it; the lamp would cast against its own light
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s: int in mesh.mesh.get_surface_count():
		var original: Material = mesh.mesh.surface_get_material(s)
		var key: String = original.resource_name if original != null else ""
		var made: Material = OfficeDeskLook.surface(key)
		if key == "DeskGlass":
			made = _glass
		elif key == "DeskBulb":
			made = _bulb
		if made != null:
			mesh.set_surface_override_material(s, made)


func _add_lights() -> void:
	_key.transform = Transform3D(Basis.IDENTITY, Vector3(-5.0, 14.0, -2.5)).looking_at(
		Vector3(1.5, 0.0, 0.5)
	)
	_key.spot_range = 30.0
	_key.spot_angle = 58.0
	_key.spot_attenuation = 0.7
	_key.shadow_enabled = true
	_key.shadow_bias = 0.25
	_key.shadow_normal_bias = 4.0
	_key.shadow_blur = 1.6
	_tube.position = Vector3(-10.4, 3.4, -4.2)
	_tube.omni_range = 9.0
	_tube.light_specular = 0.2
	_tube.light_color = Color(1.0, 0.85, 0.5)
	_side.position = Vector3(15.0, 6.0, -7.0)
	_side.omni_range = 16.0
	_side.light_energy = 1.6
	_side.light_specular = 0.3
	_wall.position = Vector3(1.6, 5.6, -7.4)
	_wall.omni_range = 9.0
	_wall.light_specular = 0.0
	for light: Light3D in [_key, _tube, _side, _wall]:
		light.light_bake_mode = Light3D.BAKE_DISABLED
		add_child(light)
	_room.background_mode = Environment.BG_COLOR
	_room.background_color = Color(0.02, 0.02, 0.02)
	_room.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_room.ambient_light_color = Color(0.6, 0.62, 0.7)
	_room.sky = _reflections()
	_room.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_room.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = _room
	add_child(world)


## What brass, enamel and glass mirror: a dark room with a warm glow overhead.
static func _reflections() -> Sky:
	var look := ProceduralSkyMaterial.new()
	look.sky_top_color = Color(0.62, 0.47, 0.3)
	look.sky_horizon_color = Color(0.1, 0.1, 0.11)
	look.sky_curve = 0.5
	look.ground_horizon_color = Color(0.1, 0.07, 0.05)
	look.ground_bottom_color = Color(0.16, 0.08, 0.04)
	var made := Sky.new()
	made.sky_material = look
	made.radiance_size = Sky.RADIANCE_SIZE_64
	return made
