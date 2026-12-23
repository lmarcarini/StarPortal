class_name ArtefactStage
extends SubViewportContainer
## The artefact on a turntable, in its own small 3D world: the def's model (a crate when it has
## none) in the dark under three lamps. Drag turns it, the wheel zooms, and with the focus the
## arrow keys do both; near a tall object, dragging up and down also climbs it. Until it is
## touched it turns slowly (not with ambient movement off). The Spine's discs drift as they do
## in the hall while the Ring is quiet ([SpineDiscs]).
## Presentation only; a headless run builds no model.
## Bible: docs/content/m4-core-systems.md section 5 (The artefacts screen)

## What stands in for an artefact without a model of its own.
const FALLBACK: String = "res://art/3d/essentials/Prop_Crate.gltf"
## Radians one pixel of drag, and one press of an arrow key, turns.
const DRAG_TURN: float = 0.008
const STEP_TURN: float = 0.2
## Radians a second it turns by itself.
const IDLE_TURN: float = 0.25
## Zoom: 1 shows it whole; the nearest is this share of that distance.
const NEAREST: float = 0.22
const ZOOM_STEP: float = 0.88
## How far up or down the camera may tilt, in radians.
const MOST_TILT: float = 1.1
const _FOV: float = 32.0
## Room left round the whole object.
const _MARGIN: float = 1.12
const _GROUND: Color = Color.BLACK
## How far a radian of tilt climbs a tall object in a close look, as a share of its height.
const _CLIMB: float = 0.45

var _viewport: SubViewport = SubViewport.new()
var _camera: Camera3D = Camera3D.new()
var _model: Node3D = null
var _discs: SpineDiscs = null
var _quiet: RingLook = RingLook.new()
var _box: AABB = AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
var _yaw: float = 0.5
var _tilt: float = 0.12
var _zoom: float = 1.0
## How far above its centre the camera looks, in metres: up and down also climbs when near.
var _lift: float = 0.0
var _touched: bool = false


func _init() -> void:
	stretch = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	_viewport.own_world_3d = true
	_viewport.gui_disable_input = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	add_child(_viewport)
	_camera.fov = _FOV
	_camera.current = true
	_viewport.add_child(_camera)
	_viewport.add_child(_sky())
	_viewport.add_child(_lamp(Vector3(-35, -40, 0), Color("#ffe9cf"), 1.5))
	_viewport.add_child(_lamp(Vector3(-20, 140, 0), Color("#8fc4ff"), 2.0))
	_viewport.add_child(_lamp(Vector3(15, 30, 0), Color("#a9b8c4"), 0.5))


## Shows [param def]'s model whole, from the front.
func show_artefact(def: ArtefactDef) -> void:
	if _model != null:
		_model.queue_free()
		_model = null
		_discs = null
	_yaw = 0.5
	_tilt = 0.12
	_zoom = 1.0
	_lift = 0.0
	_touched = false
	if Station3D.is_enabled():
		var scene: PackedScene = null if def == null else def.model
		if scene == null:
			scene = load(FALLBACK) as PackedScene
		_model = scene.instantiate() as Node3D
		_viewport.add_child(_model)
		_discs = SpineDiscs.of(_model)
		_box = _bounds(_model)
	_place()


## Turns the view by [param angle] (x round it, y up and down), in radians.
func turn(angle: Vector2) -> void:
	_touched = true
	_yaw = wrapf(_yaw + angle.x, -PI, PI)
	_tilt = clampf(_tilt + angle.y * _zoom, -MOST_TILT, MOST_TILT)
	_lift += angle.y * _CLIMB * _box.size.y * (1.0 - _zoom)
	_place()


## Moves nearer ([param steps] above 0) or away.
func zoom(steps: int) -> void:
	_touched = true
	_zoom = clampf(_zoom * pow(ZOOM_STEP, steps), NEAREST, 1.0)
	_place()


## The turn round and the tilt, in radians.
func get_turn() -> Vector2:
	return Vector2(_yaw, _tilt)


## The zoom: 1 whole, [constant NEAREST] closest.
func get_zoom() -> float:
	return _zoom


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var motion: bool = Settings.get_bool(&"display", &"ambient_movement")
	if _discs != null:
		_discs.advance(delta, _quiet, null, motion)
	if motion and not _touched:
		_yaw = wrapf(_yaw + IDLE_TURN * delta, -PI, PI)
		_place()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place()


func _gui_input(event: InputEvent) -> void:
	var drag: InputEventMouseMotion = event as InputEventMouseMotion
	if drag != null and drag.button_mask & MOUSE_BUTTON_MASK_LEFT:
		turn(Vector2(-drag.relative.x, drag.relative.y) * DRAG_TURN)
		accept_event()
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed:
		if click.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(1)
			accept_event()
		elif click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(-1)
			accept_event()
		return
	_key_input(event)


func _key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_left", true):
		turn(Vector2(-STEP_TURN, 0))
	elif event.is_action_pressed(&"ui_right", true):
		turn(Vector2(STEP_TURN, 0))
	elif event.is_action_pressed(&"ui_up", true):
		zoom(1)
	elif event.is_action_pressed(&"ui_down", true):
		zoom(-1)
	else:
		return
	accept_event()


# Puts the camera on its orbit: far enough to hold the whole box at zoom 1.
func _place() -> void:
	if not is_node_ready():
		return
	var half: float = tan(deg_to_rad(_FOV) * 0.5)
	var aspect: float = maxf(0.2, size.x / maxf(1.0, size.y))
	var wide: float = Vector2(_box.size.x, _box.size.z).length() * 0.5
	var whole: float = maxf(_box.size.y * 0.5 / half, wide / (half * aspect)) * _MARGIN + wide
	var reach: float = _box.size.y * 0.5 * (1.0 - _zoom)
	_lift = clampf(_lift, -reach, reach)
	var centre: Vector3 = _box.get_center() + Vector3(0, _lift, 0)
	var way: Vector3 = Vector3(sin(_yaw) * cos(_tilt), sin(_tilt), cos(_yaw) * cos(_tilt))
	_camera.look_at_from_position(centre + way * whole * _zoom, centre, Vector3.UP)


static func _bounds(root: Node3D) -> AABB:
	var found: AABB = AABB()
	var first: bool = true
	for node: Node in root.find_children("*", "VisualInstance3D", true, false):
		var part: VisualInstance3D = node as VisualInstance3D
		var place: Transform3D = Transform3D.IDENTITY
		var up: Node3D = part
		while up != null and up != root:
			place = up.transform * place
			up = up.get_parent() as Node3D
		var box: AABB = place * part.get_aabb()
		found = box if first else found.merge(box)
		first = false
	return AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE) if first else found


static func _lamp(degrees: Vector3, colour: Color, energy: float) -> DirectionalLight3D:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = degrees
	lamp.light_color = colour
	lamp.light_energy = energy
	lamp.light_specular = 0.35
	return lamp


static func _sky() -> WorldEnvironment:
	var sky := WorldEnvironment.new()
	var look := Environment.new()
	look.background_mode = Environment.BG_COLOR
	look.background_color = _GROUND
	look.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	look.ambient_light_color = Color("#6f8296")
	look.ambient_light_energy = 0.5
	look.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	look.glow_enabled = true
	sky.environment = look
	return sky
