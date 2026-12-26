class_name BaseView3D
extends SubViewportContainer
## The Base as a 3D cut-away (M16-10): a SubViewport with a BaseShell3D, the lights and
## environment, lift and stairs arrows and a BaseCamera, to stand in the Base station's centre
## region in place of the 2D plan. Camera controls (only while the view is visible):
## Q and E (or the stick clicks) turn it 90 degrees, unless [member turn_blocked] says a room is
## being placed (placement keeps Q and E); the wheel and the triggers zoom; the screen edge, the
## arrow keys and the right stick pan. The shell's cut-away follows the camera when a turn ends.
## The wheel and a right drag are the plan's (it moves this camera through CameraZoomPan);
## selecting, placing and tags are the plan's too, over this view (M16-12): the view lets the
## mouse through. The people on the level are drawn by [BasePeople3D] (M16-13).
## Design: docs/content/base-3d.md section 2

## Pixels from the view's edge that pan with the mouse.
const EDGE_PX: float = 14.0
## Pan speed, view heights per second, and zoom speed of the triggers, ranges per second.
const PAN_SPEED: float = 0.7
const TRIGGER_ZOOM_SPEED: float = 0.9
## Zoom a freshly shown level starts at (0 whole level, 1 about two rooms).
const START_ZOOM: float = 0.3
const _DEAD: float = 0.2

## Returns true while turning must be left alone (a room is being placed); empty: never.
var turn_blocked: Callable = Callable()

var _crates: Array[Vector2i] = []
var _surround: BaseSurround3D = BaseSurround3D.new()
var _floors: RoomFloors3D = RoomFloors3D.new()

@onready var shell: BaseShell3D = %Shell
@onready var camera: BaseCamera = %Camera
@onready var dressing: BaseDressing3D = %Dressing
@onready var markers: BaseMarkers3D = %Markers
@onready var artefacts: BaseArtefacts3D = %Artefacts
@onready var people: BasePeople3D = %People
@onready var _lights: BaseLights = %Lights
@onready var _viewport: SubViewport = %Viewport


func _ready() -> void:
	resized.connect(_on_resized)
	_viewport.add_child(_surround)
	_viewport.add_child(_floors)
	people.bind(dressing, camera)
	camera.turn_finished.connect(shell.set_quarter)
	_on_resized()


func _process(delta: float) -> void:
	_lights.follow(camera.yaw())
	var simulation: Simulation = SimClock.simulation
	if simulation != null:
		artefacts.advance(simulation.state, delta, is_visible_in_tree())
		_sync_crates(simulation.state)
	if not is_visible_in_tree():
		return
	if simulation != null:
		people.step(simulation.state, delta, SimClock.tick_fraction())
	var pan: Vector2 = pan_input()
	if pan != Vector2.ZERO:
		camera.pan(pan * camera.size * PAN_SPEED * delta)
	var zoom: float = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT)
	zoom -= Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
	if absf(zoom) > _DEAD:
		camera.zoom_by(zoom * TRIGGER_ZOOM_SPEED * delta)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var step: int = turn_step(event)
	if step == 0 or _blocked():
		return
	camera.turn(step)
	get_viewport().set_input_as_handled()


## Shows level [param level] of [param base] ([param defs]: def id -> RoomDef), framed whole.
func setup(base: BaseState, defs: Dictionary, level: int) -> void:
	var cells: Vector2 = Vector2(base.grid_size)
	var edge: float = BaseKit.CELL_M
	var ground: Rect2 = Rect2(-edge * 0.5, -edge * 0.5, cells.x * edge, cells.y * edge)
	camera.frame(ground, _aspect())
	_surround.fit(ground.grow(edge))
	camera.snap_to(0)
	camera.zoom_by(START_ZOOM)
	shell.setup(base, defs, level)
	dressing.setup(base, defs, level)
	_floors.setup(base, defs, level)
	shell.set_quarter(0)
	markers.setup(base, defs, level)
	artefacts.show_level(level)
	people.show_level(level)


## Draws the next frame even while hidden ([param on]), or only while visible again.
func set_drawn_hidden(on: bool) -> void:
	_viewport.render_target_update_mode = (
		SubViewport.UPDATE_ONCE if on else SubViewport.UPDATE_WHEN_VISIBLE
	)


## Shows another level (the level keys call this through the Base host).
func show_level(level: int) -> void:
	shell.show_level(level)
	dressing.show_level(level)
	_floors.show_level(level)
	markers.show_level(level)
	artefacts.show_level(level)
	people.show_level(level)


## Puts [param world] in the 3D world (the plan's floor shapes) and [param screen] over the
## picture (the room tags). The mouse goes through this view to the plan (M16-12).
func add_overlays(world: Node3D, screen: Control) -> void:
	_viewport.add_child(world)
	add_child(screen)


## The pan asked for now, x right and y up the screen, each -1..1: the arrow keys, the right
## stick (research_pan_* actions) and the mouse at the edge of the view. The D-pad and the left
## stick move the plan's cell cursor instead.
func pan_input() -> Vector2:
	var out: Vector2 = Vector2(
		Input.get_axis(&"base_pan_left", &"base_pan_right"),
		Input.get_axis(&"base_pan_down", &"base_pan_up")
	)
	out += Vector2(
		Input.get_axis(&"research_pan_left", &"research_pan_right"),
		Input.get_axis(&"research_pan_down", &"research_pan_up")
	)
	if DisplayServer.window_is_focused():
		out += edge_pan(get_local_mouse_position(), size)
	return out.limit_length(1.0)


## +1 for a right turn (view_next, E, or a click of the right stick), -1 for a left one, else 0.
static func turn_step(event: InputEvent) -> int:
	var key: InputEventKey = event as InputEventKey
	if key != null:
		if InputActions.is_new_press(event, &"view_next"):
			return 1
		if InputActions.is_new_press(event, &"view_previous"):
			return -1
		return 0
	var pad: InputEventJoypadButton = event as InputEventJoypadButton
	if pad != null and pad.pressed:
		if pad.button_index == JOY_BUTTON_RIGHT_STICK:
			return 1
		if pad.button_index == JOY_BUTTON_LEFT_STICK:
			return -1
	return 0


## The pan a mouse at [param point] asks for in a view [param extent] big: -1..1 per axis, 0
## when the point is not within [constant EDGE_PX] of an edge or is outside the view.
static func edge_pan(point: Vector2, extent: Vector2) -> Vector2:
	if point.x < 0.0 or point.y < 0.0 or point.x > extent.x or point.y > extent.y:
		return Vector2.ZERO
	var out: Vector2 = Vector2.ZERO
	if point.x < EDGE_PX:
		out.x = -1.0
	elif point.x > extent.x - EDGE_PX:
		out.x = 1.0
	if point.y < EDGE_PX:
		out.y = 1.0
	elif point.y > extent.y - EDGE_PX:
		out.y = -1.0
	return out


func _blocked() -> bool:
	return turn_blocked.is_valid() and turn_blocked.call() == true


func _aspect() -> float:
	return size.x / maxf(1.0, size.y)


func _on_resized() -> void:
	if camera != null:
		camera.set_aspect(_aspect())


# Gives the dressing the crates on the storage rooms' shelves when one arrived, left or moved
# (the other artefacts stand on their hover pallets, [BaseArtefacts3D]).
func _sync_crates(state: GameState) -> void:
	var held: ArtefactsState = artefacts.crates(state)
	var found: Array[Vector2i] = []
	for record: ArtefactRecord in held.items:
		found.append(Vector2i(record.uid, record.room_uid))
	if found == _crates:
		return
	_crates = found
	dressing.set_artefacts(held)
