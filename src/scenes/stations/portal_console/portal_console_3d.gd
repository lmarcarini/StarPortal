class_name PortalConsole3D
extends Node3D
## The portal console as a real panel: the Blender model [constant MODEL] (made by
## tools/gate/build_portal_console.py) hung from the hall's camera, so it stands at the foot of the
## view, lit by the hall, by the open wormhole and by lamps of its own. It rises when the portal
## view opens and sinks when it closes ([member raised]). PortalConsole tells it what to show: the
## pictures on its tubes, its lamps, and how far each moving part has gone (move, tap). It knows no
## game state.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The console's model.
const MODEL: String = "res://art/3d/gate/portal_console.glb"
## The render layer the console alone stands on, so its own lamps leave the hall as it is.
const LAYER: int = 1 << 9
## Seconds it takes to rise or sink, and how far it goes down, in metres.
const RISE_SECONDS: float = 0.6
const SUNK: float = 0.75
## How each part moves from rest to its end: the axis and angle (degrees) it turns through from
## and to, and how far it sinks into the panel, in metres.
const MOVES: Dictionary[StringName, Array] = {
	&"CutGuard": [Vector3.RIGHT, 0.0, -105.0, 0.0],
	&"CutButton": [Vector3.RIGHT, 0.0, 0.0, 0.018],
	&"LaunchLever": [Vector3.RIGHT, 0.0, -34.0, 0.0],
	&"ShutterLever": [Vector3.RIGHT, 0.0, -58.0, 0.0],
	&"TalkKey": [Vector3.RIGHT, 0.0, 0.0, 0.008],
	&"MissionKey": [Vector3.RIGHT, 0.0, 0.0, 0.010],
	&"ToggleWorld": [Vector3.RIGHT, 56.0, 0.0, 0.0],
	&"ToggleTeam": [Vector3.RIGHT, 0.0, -56.0, 0.0],
	&"DialNeedle": [Vector3.UP, 120.0, -120.0, 0.0],
}
## Moves per second, and the seconds a tapped part stays down.
const SPEED: float = 7.0
const TAP_SECONDS: float = 0.16
## The colour over a part under the pointer.
const HOT: Color = Color(0.17, 0.07, 0.02)
## The mission key lit and dull.
const MISSION_ON: Color = Color(0.8, 0.4, 0.07)
const MISSION_OFF: Color = Color(0.13, 0.085, 0.045)
## Light of the tubes awake and asleep, and of the wormhole on the panel.
const TUBE_LIGHT: float = 0.8
const TUBE_ASLEEP: float = 0.25
const WORMHOLE_LIGHT: float = 3.2
const BLUE: Color = Color(0.3, 0.62, 1.0)
const RED: Color = Color(1.0, 0.32, 0.24)

## True while the portal view is up.
var raised: bool = false
## True while the controls wait (people on the ramp): the tubes go dim.
var asleep: bool = false
## True while a wormhole is open: its blue light falls on the panel.
var wormhole: bool = false
## True while the far side is held: the horizon and its light on the panel are red.
var hostile: bool = false

var _model: Node3D = null
var _height: float = 0.0
var _rest: Dictionary[StringName, Transform3D] = {}
var _goal: Dictionary[StringName, float] = {}
var _at: Dictionary[StringName, float] = {}
var _taps: Dictionary[StringName, float] = {}
var _glows: Dictionary[StringName, StandardMaterial3D] = {}
var _lamps: Dictionary[StringName, StandardMaterial3D] = {}
var _tubes: Array[StandardMaterial3D] = []
var _views: Array[SubViewport] = []
var _horizon: OmniLight3D = null
var _mission_key: StandardMaterial3D = PortalConsoleLook.lamp()


func _init() -> void:
	name = &"PortalConsole3D"
	_model = (load(MODEL) as PackedScene).instantiate() as Node3D
	add_child(_model)
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		_dress(node as MeshInstance3D)
	for id: StringName in MOVES:
		_rest[id] = part(id).transform
		_goal[id] = 0.0
		_at[id] = 0.0
		_taps[id] = 0.0
		var glow: StandardMaterial3D = PortalConsoleLook.glow()
		_glows[id] = glow
		(part(id) as MeshInstance3D).material_overlay = glow
		_pose(id)
	_mission_key.emission = MISSION_ON
	(part("MissionKey") as MeshInstance3D).set_surface_override_material(0, _mission_key)
	light_mission_key(false)
	_horizon = _add_light(Vector3(0.0, 0.35, -2.9), BLUE, 0.0)
	_add_light(Vector3(-0.9, 0.6, -0.9), Color(1.0, 0.88, 0.74), 0.9)
	_add_light(Vector3(0.9, 0.6, -0.9), Color(1.0, 0.88, 0.74), 0.7)
	_settle()


func _process(delta: float) -> void:
	_height = move_toward(_height, 1.0 if raised else 0.0, delta / RISE_SECONDS)
	_settle()
	if not visible:
		return
	_horizon.light_color = RED if hostile else BLUE
	_horizon.light_energy = move_toward(
		_horizon.light_energy, WORMHOLE_LIGHT if wormhole else 0.0, WORMHOLE_LIGHT * delta * 1.5
	)
	for tube: StandardMaterial3D in _tubes:
		tube.emission_energy_multiplier = TUBE_ASLEEP if asleep else TUBE_LIGHT
	for id: StringName in MOVES:
		_taps[id] = maxf(_taps[id] - delta, 0.0)
		var goal: float = 1.0 if _taps[id] > 0.0 else _goal[id]
		if not is_equal_approx(_at[id], goal):
			_at[id] = move_toward(_at[id], goal, SPEED * delta)
			_pose(id)


## Raises the console at once, everything where it is going (warm-up and tests).
func snap() -> void:
	_height = 1.0 if raised else 0.0
	_horizon.light_energy = WORMHOLE_LIGHT if wormhole else 0.0
	for id: StringName in MOVES:
		_at[id] = _goal[id]
		_pose(id)
	_settle()


## The part or empty called [param id] in the model, or null.
func part(id: String) -> Node3D:
	return _model.find_child(id, true, false) as Node3D


## Sends moving part [param id] to [param share] of its way (0 at rest, 1 at its end).
func move(id: StringName, share: float) -> void:
	_goal[id] = clampf(share, 0.0, 1.0)


## Where moving part [param id] is going (0 to 1).
func goal_of(id: StringName) -> float:
	return _goal[id]


## Pushes part [param id] to its end for a moment.
func tap(id: StringName) -> void:
	_taps[id] = TAP_SECONDS


## Lays the pointer's warm light over part [param id], from 0 to 1.
func warm(id: StringName, share: float) -> void:
	_glows[id].albedo_color = HOT * share


## Lights lamp [param id] in [param colour], or shows it dark.
func light_lamp(id: StringName, colour: Color, on: bool) -> void:
	var glass: StandardMaterial3D = _lamps[id]
	glass.albedo_color = colour.darkened(0.8)
	glass.emission = colour
	glass.emission_energy_multiplier = 0.42 if on else 0.01


## Lights the big mission key from within, or leaves it dull.
func light_mission_key(on: bool) -> void:
	_mission_key.albedo_color = MISSION_ON if on else MISSION_OFF
	_mission_key.emission_energy_multiplier = 0.2 if on else 0.0


## Shows [param kit] ("Comms", "Shutter" or "Drone") on the panel, or the blank plates over
## its place.
func fit_kit(kit: String, fitted: bool) -> void:
	part(kit + "Kit").visible = fitted
	part(kit + "Cover").visible = not fitted


## Shows [param picture] over the whole of tube [param tube].
func show_picture(tube: String, picture: Control) -> void:
	var glass: StandardMaterial3D = PortalConsoleLook.tube(_picture(picture).get_texture())
	_tubes.append(glass)
	(part(tube) as MeshInstance3D).material_override = glass


## Stands [param picture], [param width] metres wide, upright at the place called [param at].
func show_pane(at: String, picture: Control, width: float) -> void:
	var view: SubViewport = _picture(picture)
	view.transparent_bg = true
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(width, width * picture.size.y / picture.size.x)
	var pane: MeshInstance3D = MeshInstance3D.new()
	pane.mesh = quad
	pane.material_override = PortalConsoleLook.pane(view.get_texture())
	pane.layers = LAYER
	part(at).add_child(pane)


## Where [param ids] are on a view of [param view] pixels with the console raised, seen by a camera
## with a vertical field of [param fov] degrees.
func place_of(ids: Array[String], view: Vector2, fov: float) -> Rect2:
	var scale_to: float = view.y * 0.5 / tan(deg_to_rad(fov) * 0.5)
	var out: Rect2 = Rect2()
	for id: String in ids:
		var mesh: MeshInstance3D = part(id) as MeshInstance3D
		var box: AABB = mesh.get_aabb()
		for k: int in 8:
			var at: Vector3 = mesh.transform * box.get_endpoint(k)
			var depth: float = maxf(-at.z, 0.05)
			var dot: Vector2 = view * 0.5 + Vector2(at.x, -at.y) * scale_to / depth
			out = Rect2(dot, Vector2.ZERO) if out == Rect2() else out.expand(dot)
	return out.intersection(Rect2(Vector2.ZERO, view))


func _settle() -> void:
	visible = _height > 0.0
	position.y = -SUNK * (1.0 - ease(_height, -2.0))
	for view: SubViewport in _views:
		view.render_target_update_mode = (
			SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED
		)


func _pose(id: StringName) -> void:
	var how: Array = MOVES[id]
	var axis: Vector3 = how[0]
	var from: float = how[1]
	var to: float = how[2]
	var sink: float = how[3]
	var turn: Basis = Basis(axis, deg_to_rad(lerpf(from, to, _at[id])))
	var local: Transform3D = Transform3D(turn, Vector3.DOWN * sink * _at[id])
	part(id).transform = _rest[id] * local


func _picture(picture: Control) -> SubViewport:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(picture.size)
	view.disable_3d = true
	view.gui_disable_input = true
	add_child(view)
	view.add_child(picture)
	_views.append(view)
	return view


func _dress(mesh: MeshInstance3D) -> void:
	mesh.layers = LAYER
	mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	for s: int in mesh.mesh.get_surface_count():
		var original: Material = mesh.mesh.surface_get_material(s)
		var key: String = original.resource_name if original != null else ""
		var made: Material = PortalConsoleLook.surface(key)
		if key == "ConsoleLamp":
			var glass: StandardMaterial3D = PortalConsoleLook.lamp()
			_lamps[mesh.name] = glass
			made = glass
			light_lamp(mesh.name, Color.WHITE, false)
		if made != null:
			mesh.set_surface_override_material(s, made)


func _add_light(at: Vector3, colour: Color, energy: float) -> OmniLight3D:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = at
	lamp.light_color = colour
	lamp.light_energy = energy
	lamp.light_specular = 0.25
	lamp.omni_range = 3.4
	lamp.light_cull_mask = LAYER
	lamp.light_bake_mode = Light3D.BAKE_DISABLED
	add_child(lamp)
	return lamp
