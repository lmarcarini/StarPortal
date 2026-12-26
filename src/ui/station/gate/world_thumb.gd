class_name WorldThumb
extends Control
## A small picture of a world (destination cards, the team report, the Office's field reports):
## the Drone's photo of the world, cropped to fill, and nothing else (owner, 2026-12-17); a
## generic dark frame with the Ring's mark until the Drone has photographed the world. It needs
## no research (owner, 2026-12-22) and appears by itself after the flight. A photo not yet saved
## is drawn and saved here, by one thumb at a time.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Destinations)

## Seconds without a covering screen before a missing photo is drawn here after a flight: the
## Drone's own screen saves it first.
const PATIENCE: float = 3.0

## Worlds whose photo some thumb is drawing now.
static var _capturing: Dictionary[StringName, bool] = {}

var _photo: Texture2D = null
var _world_id: StringName = &""
## Seconds waited for the photo, with no screen covering the station.
var _waited: float = 0.0
## The world whose photo this thumb is drawing, or &"".
var _drawing: StringName = &""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(120, 68)
	set_process(false)


func _enter_tree() -> void:
	EventBus.drone_landed.connect(_on_drone_landed)
	EventBus.drone_lost.connect(_on_drone_lost)
	if _photo == null:
		_show_drone_photo(PATIENCE)


func _exit_tree() -> void:
	EventBus.drone_landed.disconnect(_on_drone_landed)
	EventBus.drone_lost.disconnect(_on_drone_lost)
	_end_capture()


## Waits for the photo: takes it once saved, else draws it when nobody else does.
func _process(delta: float) -> void:
	if not is_visible_in_tree() or _capturing.has(_world_id):
		return
	_photo = DronePhotoSaver.photo_of(_world_id)
	if _photo != null:
		set_process(false)
		queue_redraw()
		return
	_waited = 0.0 if CoverShield.covered(get_tree()) else _waited + delta
	# Drawing a world stops the picture for a moment: one at a time, not all of them at once.
	if _waited < PATIENCE or not _capturing.is_empty():
		return
	set_process(false)
	if DroneCamera.can_render():
		_capture(_state())


## Shows [param world_id] (&"" for a never-reached address): its Drone photo once the Drone
## has taken one, else the dark frame.
func show_world(world_id: StringName) -> void:
	_world_id = world_id
	_photo = null
	_show_drone_photo(PATIENCE)
	queue_redraw()


## True when a world's picture is drawn (not the generic frame).
func has_picture() -> bool:
	return _photo != null


## Loads the world's photo, or waits for it when it is not saved yet ([param waited] seconds
## already counted).
func _show_drone_photo(waited: float) -> void:
	set_process(false)
	var state: GameState = _state()
	if state == null or _world_id.is_empty() or not state.probes.has_photo(_world_id, "wide"):
		return
	_photo = DronePhotoSaver.photo_of(_world_id)
	_waited = waited
	set_process(_photo == null)
	queue_redraw()


func _on_drone_landed(world_id: StringName) -> void:
	if world_id == _world_id and _photo == null:
		_show_drone_photo(0.0)


func _on_drone_lost(world_id: StringName, _reason: StringName) -> void:
	_on_drone_landed(world_id)


func _state() -> GameState:
	return SimClock.simulation.state if SimClock.simulation != null else null


func _capture(state: GameState) -> void:
	var scene: WorldScene = null if state == null else SceneNow.of(state, _world_id)
	var spec: DroneSetSpec = DroneSetBuilder.for_scene(scene) if scene != null else null
	if spec == null:
		return
	var stamp: String = DronePhotoRules.stamp(
		AddressCode.of_world(_world_id, state), ClockText.time_text(_wide_tick(state))
	)
	var camera := DroneCamera.new()
	add_child(camera)
	var wanted: StringName = _world_id
	_drawing = wanted
	_capturing[wanted] = true
	var image: Image = await camera.capture(spec, stamp)
	_end_capture()
	camera.queue_free()
	if image == null or not DronePhotoSaver.save(wanted, image):
		return
	if wanted == _world_id:
		_photo = ImageTexture.create_from_image(image)
		queue_redraw()


## Lets another thumb draw the photo (also when this one leaves the tree half way).
func _end_capture() -> void:
	_capturing.erase(_drawing)
	_drawing = &""


func _wide_tick(state: GameState) -> int:
	for photo: Dictionary in state.probes.photos:
		if photo["world_id"] == String(_world_id) and photo["kind"] == "wide":
			return type_convert(photo["tick"], TYPE_INT)
	return state.clock.tick


func _draw() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, size)
	if _photo != null:
		draw_texture_rect_region(_photo, r, _cover_region(_photo.get_size()))
		return
	draw_rect(r, Color("#1b1c1a"))
	HardwareIcons.draw(self, &"gate", Rect2(size * 0.3, size * 0.4), Color("#4a4740"))


## The part of a [param source]-sized picture that fills this control without stretching.
func _cover_region(source: Vector2) -> Rect2:
	if size.x <= 0.0 or size.y <= 0.0:
		return Rect2(Vector2.ZERO, source)
	var scale: float = maxf(size.x / source.x, size.y / source.y)
	var shown: Vector2 = size / scale
	return Rect2((source - shown) * 0.5, shown)
