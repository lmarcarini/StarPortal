class_name DroneLaunch
extends Control
## The Drone seen leaving (docs/content/location-record.md section 4, Step 3): it lifts off its
## station in the hall (or off the DRONE key), flies into the open Ring, shrinking
## with distance, and splashes into the horizon; a ripple spreads over it and the screen flashes
## white, then [signal finished]. Drawn over everything else, in screen space: the Drone is its
## own small 3D model (DroneModel3D) seen from behind. Reads no state.
## Bible: docs/content/location-record.md section 4 (Step 3)

## The flight reached the white flash.
signal finished

## Seconds of each part: the lift, the flight, the splash and the flash.
const LIFT: float = 0.45
const FLIGHT: float = 1.3
const SPLASH: float = 0.45
const FLASH: float = 0.3
const SECONDS: float = LIFT + FLIGHT + SPLASH + FLASH
## How far the Drone lifts above where it rests, in pixels, and how big it is drawn there (a
## share of the start rect's height).
const LIFT_HEIGHT: float = 90.0
const BAY_SHARE: float = 1.77
## The Drone's size at the horizon, as a share of the Ring's radius.
const HORIZON_SHARE: float = 0.3
## The render's camera: its field of view (degrees), its distance (metres), its pitch in flight
## (radians), and how many metres of the Drone's surroundings the render is high.
const FOV: float = 40.0
const DISTANCE: float = 2.86
const PITCH: float = 0.43
const FRAME_METRES: float = 2.08
## The model's render size.
const RENDER: Vector2i = Vector2i(320, 320)
const RIPPLE: Color = Color(0.75, 0.9, 1.0)

var _seconds: float = 0.0
var _running: bool = false
var _from: Vector2 = Vector2.ZERO
var _start_size: float = 100.0
var _to: Vector2 = Vector2.ZERO
var _radius: float = 100.0
var _view := SubViewport.new()
var _drone := DroneModel3D.new()
var _camera := Camera3D.new()
## How far above the Drone the camera is as it starts, radians.
var _start_pitch: float = PITCH


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.size = RENDER
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_view.add_child(_drone)
	_drone.turns = 12.0
	_camera.fov = FOV
	_view.add_child(_camera)
	_aim(1.0)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	_view.add_child(sun)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.4, 0.45, 0.55)
	var world := WorldEnvironment.new()
	world.environment = environment
	_view.add_child(world)
	set_process(false)


## Flies from [param from] (the Drone's or key's screen rect) into the Ring at [param to] of
## screen radius [param radius]. [param pitch] is how far above it the camera is where it
## rests (radians), so it leaves its station without a jump.
func start(from: Rect2, to: Vector2, radius: float, pitch: float = PITCH) -> void:
	_start_pitch = pitch
	_aim(0.0)
	_from = from.get_center()
	_start_size = maxf(from.size.y * BAY_SHARE, 60.0)
	_to = to
	_radius = maxf(radius, 20.0)
	_seconds = 0.0
	_running = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	set_process(true)
	queue_redraw()


## Stops without finishing.
func stop() -> void:
	_running = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	set_process(false)
	queue_redraw()


## True while it plays.
func is_running() -> bool:
	return _running


## Runs [param seconds] on (what _process does each frame); tests call it directly.
func advance(seconds: float) -> void:
	if not _running:
		return
	_seconds += seconds
	_aim(_ease(clampf(_seconds / (LIFT + FLIGHT * 0.5), 0.0, 1.0)))
	queue_redraw()
	if _seconds >= SECONDS:
		stop()
		finished.emit()


## Where the Drone is at [param seconds], flying from [param from] into [param to].
static func position_at(seconds: float, from: Vector2, to: Vector2) -> Vector2:
	var lifted: Vector2 = from - Vector2(0, LIFT_HEIGHT)
	if seconds < LIFT:
		return from.lerp(lifted, _ease(seconds / LIFT))
	var share: float = _ease(clampf((seconds - LIFT) / FLIGHT, 0.0, 1.0))
	var bend: Vector2 = lifted.lerp(to, 0.5) - Vector2(0, LIFT_HEIGHT)
	return lifted.lerp(bend, share).lerp(bend.lerp(to, share), share)


## How big the Drone is at [param seconds], from [param start] at rest to [param end] at the
## horizon.
static func size_at(seconds: float, start: float, end: float) -> float:
	var share: float = clampf((seconds - LIFT) / FLIGHT, 0.0, 1.0)
	return lerpf(start, end, share * share)


## Turns the render's camera from how the Drone is seen at rest ([param share] 0) to its view in
## flight (1).
func _aim(share: float) -> void:
	var pitch: float = lerpf(_start_pitch, PITCH, share)
	var eye := Vector3(0.0, sin(pitch), cos(pitch))
	_camera.look_at_from_position(eye * DISTANCE, Vector3.ZERO)


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	if not _running:
		return
	var arrive: float = LIFT + FLIGHT
	if _seconds < arrive:
		var at: Vector2 = position_at(_seconds, _from, _to)
		var side: float = size_at(_seconds, _start_size, _radius * HORIZON_SHARE)
		var rect := Rect2(at - Vector2(side, side) * 0.5, Vector2(side, side))
		draw_texture_rect(_view.get_texture(), rect, false)
		return
	var splash: float = clampf((_seconds - arrive) / SPLASH, 0.0, 1.0)
	for ring: int in 3:
		var grow: float = clampf(splash * 1.4 - ring * 0.2, 0.0, 1.0)
		if grow <= 0.0:
			continue
		var colour := Color(RIPPLE, (1.0 - grow) * 0.8)
		draw_arc(_to, _radius * (0.1 + grow * 0.9), 0.0, TAU, 64, colour, 6.0 * (1.0 - grow) + 1.0)
	draw_circle(_to, _radius * 0.9, Color(RIPPLE, (1.0 - splash) * 0.35))
	var flash: float = clampf((_seconds - arrive - SPLASH * 0.5) / (SPLASH * 0.5 + FLASH), 0.0, 1.0)
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, flash))


static func _ease(share: float) -> float:
	return share * share * (3.0 - 2.0 * share)
