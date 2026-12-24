class_name DroneFeed
extends Control
## The Drone's live feed (docs/content/location-record.md section 4, Step 3), filling its
## parent: the world's 3D set drawn through the Drone's camera (DroneCamera.framed) while the
## camera flies the pre-set sweep (DroneSweepRules). The picture carries its stamp (the world's
## name and the time, as the photo does); a compass strip sits over it. At the sweep's PHOTO_AT
## it saves that very frame as the record's photo (DronePhotoRules), so feed and photo match. A
## lost Drone's feed cuts to static at LOSS_AT. Without a renderer (headless) it shows only the
## overlay; time still runs. Reads no state.
## Bible: docs/content/location-record.md section 4 (Step 3)

## The sweep ended (or the feed was cut and the static has played).
signal finished
## The signal of a lost Drone broke off: static from here.
signal cut

## Phases: IDLE (nothing to show), FLYING, STATIC (signal lost), DONE.
enum Phase { IDLE, FLYING, STATIC, DONE }

## Seconds the static shows before the feed ends.
const STATIC_SECONDS: float = 2.5
const _TEXT: Color = Color(0.94, 0.95, 0.92)
const _MARK: Color = Color(0.86, 0.16, 0.12)
const _FONT_SIZE: int = 24
const _COMPASS_WIDTH: float = 520.0
## Compass ticks every this many degrees; letters on the quarters.
const _TICK_DEGREES: float = 15.0

var _phase: Phase = Phase.IDLE
var _world_id: StringName = &""
var _is_lost: bool = false
var _seconds: float = 0.0
var _photo_taken: bool = false
var _spec: DroneSetSpec = null
var _picture: SubViewport = null
## Makes the team in the next flight's picture ([method set_cast]).
var _cast: Callable = Callable()
## The next flight's picture, built ahead by [method prepare]; null when none is.
var _ready_picture: SubViewport = null
var _screen := TextureRect.new()
var _heading: float = 0.0
var _static_title: String = ""
var _static_reason: String = ""
var _thermal: bool = false
var _thermal_tag: String = ""


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_screen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.show_behind_parent = true
	add_child(_screen)
	set_process(false)


## Starts the sweep over [param spec] (null: no set to draw) of [param world_id], stamped
## [param stamp] (DronePhotoRules.stamp); [param lost] cuts it to static at LOSS_AT.
func play(spec: DroneSetSpec, world_id: StringName, stamp: String, lost: bool) -> void:
	stop()
	_phase = Phase.IDLE
	_spec = spec
	_world_id = world_id
	_is_lost = lost
	_seconds = 0.0
	_photo_taken = false
	_thermal = false
	_phase = Phase.FLYING
	if spec != null and DroneCamera.can_render():
		_picture = _take_picture(spec, stamp)
		var team: DroneTeam = _cast.call(spec) if _cast.is_valid() else null
		DroneCamera.add_team(_picture, team)
		_screen.texture = _picture.get_texture()
	_pose_camera()
	set_process(true)
	queue_redraw()


## Sets who is seen on the next flights: [param cast] makes the team there for a set
## (Callable(DroneSetSpec) -> DroneTeam, null for nobody).
func set_cast(cast: Callable) -> void:
	_cast = cast


## Builds the picture of [param spec] now and draws it once, out of sight, so [method play] of
## the same set opens without a pause. Replaces the one prepared before.
func prepare(spec: DroneSetSpec) -> void:
	forget_prepared()
	if spec == null or not DroneCamera.can_render():
		return
	_ready_picture = DroneCamera.framed(spec, "")
	DroneCamera.draw_once(_ready_picture)
	add_child(_ready_picture)


## True while a picture waits for the next flight.
func is_prepared() -> bool:
	return _ready_picture != null


## Frees the picture prepared and not flown.
func forget_prepared() -> void:
	if _ready_picture != null:
		_ready_picture.queue_free()
		_ready_picture = null


## Shows the static with [param title] and [param reason] (a loss), then ends.
func set_static_text(title: String, reason: String) -> void:
	_static_title = title
	_static_reason = reason


## Turns the thermal camera on or off (the screen offers it only with research E16), and sets
## the [param tag] shown over the picture while it is on.
func set_thermal(on: bool, tag: String = "") -> void:
	_thermal = on
	_thermal_tag = tag
	if _picture != null:
		DroneCamera.set_thermal(_picture, on)
	queue_redraw()


## True while the thermal camera is on.
func is_thermal() -> bool:
	return _thermal


## Ends the feed now: frees the set and emits finished once.
func stop() -> void:
	var was_running: bool = _phase == Phase.FLYING or _phase == Phase.STATIC
	_phase = Phase.DONE if was_running else _phase
	set_process(false)
	_screen.texture = null
	if _picture != null:
		_picture.queue_free()
		_picture = null
	if was_running:
		finished.emit()


## Runs the feed [param seconds] on (what _process does each frame); tests call it directly.
func advance(seconds: float) -> void:
	if _phase != Phase.FLYING and _phase != Phase.STATIC:
		return
	_seconds += seconds
	var share: float = _seconds / DroneSweepRules.SECONDS
	if _phase == Phase.FLYING:
		if not _photo_taken and share >= DroneSweepRules.PHOTO_AT:
			_take_photo()
		if _is_lost and share >= DroneSweepRules.LOSS_AT:
			_cut()
		elif share >= 1.0:
			stop()
			return
		_pose_camera()
	elif _seconds >= DroneSweepRules.SECONDS * DroneSweepRules.LOSS_AT + STATIC_SECONDS:
		stop()
		return
	queue_redraw()


## Returns the phase.
func get_phase() -> Phase:
	return _phase


## True once this flight's photo was taken (at PHOTO_AT).
func is_photo_taken() -> bool:
	return _photo_taken


## Seconds flown so far.
func get_seconds() -> float:
	return _seconds


func _process(delta: float) -> void:
	advance(delta)


func _pose_camera() -> void:
	if _spec == null:
		return
	var pose: DroneSweepRules.Pose = DroneSweepRules.pose_at(
		_spec, _seconds / DroneSweepRules.SECONDS
	)
	var wobble: DroneSweepRules.Pose = DroneSweepRules.wobble(_seconds)
	pose.position += wobble.position
	pose.yaw += wobble.yaw
	pose.pitch += wobble.pitch
	_heading = DroneSweepRules.heading_degrees(pose.yaw)
	if _picture != null:
		var camera: Camera3D = DroneCamera.camera_of(_picture)
		if camera != null:
			camera.transform = pose.transform()


## The prepared picture when it is of [param spec], else a new one; stamped and drawing.
func _take_picture(spec: DroneSetSpec, stamp: String) -> SubViewport:
	if _ready_picture == null or not DroneCamera.is_of(_ready_picture, spec):
		forget_prepared()
		var made: SubViewport = DroneCamera.framed(spec, stamp)
		add_child(made)
		return made
	var taken: SubViewport = _ready_picture
	_ready_picture = null
	DroneCamera.draw_always(taken, stamp)
	return taken


## A thermal frame is not the record's photo: the old photo is dropped so the record draws the
## plain picture again (the set is the same) with this flight's stamp.
func _take_photo() -> void:
	_photo_taken = true
	if _thermal:
		DronePhotoSaver.remove(_world_id)
		return
	if _picture == null:
		return
	_save_frame.call_deferred(_world_id, _picture)


## Saves the next drawn frame of [param picture] as the photo of [param world_id].
func _save_frame(world_id: StringName, picture: SubViewport) -> void:
	await RenderingServer.frame_post_draw
	if not is_instance_valid(picture) or not picture.is_inside_tree():
		return
	DronePhotoSaver.save(world_id, picture.get_texture().get_image())


func _cut() -> void:
	_phase = Phase.STATIC
	_screen.texture = null
	if _picture != null:
		_picture.queue_free()
		_picture = null
	cut.emit()


func _draw() -> void:
	if _phase == Phase.IDLE or _phase == Phase.DONE:
		return
	if _picture == null:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.04, 0.05))
	if _phase == Phase.STATIC:
		_draw_static()
		return
	_draw_compass()
	if _thermal:
		_text(_thermal_tag, Vector2(size.x - 260.0, 28.0), HORIZONTAL_ALIGNMENT_RIGHT, 220.0)


func _draw_compass() -> void:
	var centre_x: float = size.x / 2.0
	var top: float = 28.0
	var half: float = _COMPASS_WIDTH / 2.0
	var per_degree: float = _COMPASS_WIDTH / 120.0
	draw_line(
		Vector2(centre_x - half, top + 22.0), Vector2(centre_x + half, top + 22.0), _TEXT, 1.0
	)
	var first: float = floorf((_heading - 60.0) / _TICK_DEGREES) * _TICK_DEGREES
	var degrees: float = first
	while degrees <= _heading + 60.0:
		var x: float = centre_x + (degrees - _heading) * per_degree
		var quarter: int = int(fposmod(degrees, 360.0)) % 90
		var tall: float = 10.0 if quarter == 0 else 5.0
		draw_line(Vector2(x, top + 22.0 - tall), Vector2(x, top + 22.0), _TEXT, 1.0)
		if quarter == 0:
			var letter: String = ["N", "E", "S", "W"][int(fposmod(degrees, 360.0)) / 90]
			_text(letter, Vector2(x - 40.0, top - 14.0), HORIZONTAL_ALIGNMENT_CENTER, 80.0)
		degrees += _TICK_DEGREES
	draw_line(Vector2(centre_x, top + 24.0), Vector2(centre_x, top + 34.0), _MARK, 2.0)


func _draw_static() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_seconds * 24.0)
	var cell := Vector2(size.x / 48.0, size.y / 27.0)
	for index: int in 900:
		var at := Vector2(rng.randi_range(0, 47) * cell.x, rng.randi_range(0, 26) * cell.y)
		draw_rect(Rect2(at, cell), Color(1, 1, 1, rng.randf_range(0.04, 0.3)))
	var middle: float = size.y * 0.42
	_text(_static_title, Vector2(0.0, middle), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_text(_static_reason, Vector2(0.0, middle + 40.0), HORIZONTAL_ALIGNMENT_CENTER, size.x)


func _text(
	text: String, top_left: Vector2, align: HorizontalAlignment, width: float = -1.0
) -> void:
	if text.is_empty():
		return
	var font: Font = get_theme_default_font()
	var baseline: Vector2 = top_left + Vector2(0.0, font.get_ascent(_FONT_SIZE))
	draw_string_outline(font, baseline, text, align, width, _FONT_SIZE, 5, Color(0, 0, 0, 0.8))
	draw_string(font, baseline, text, align, width, _FONT_SIZE, _TEXT)
