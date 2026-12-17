class_name WorldThumb
extends Control
## A small picture of a world (destination cards, the team report, the Office's field reports):
## the Drone's photo of the world, cropped to fill, and nothing else (owner, 2026-12-17), once
## Horizon photography (S02) is done; a generic dark frame with the Ring's mark before that, or
## until the Drone has photographed the world. A photo not yet saved is drawn and saved here.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Destinations)

var _photo: Texture2D = null
var _world_id: StringName = &""
var _capturing: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(120, 68)


func _enter_tree() -> void:
	if _photo != null or _world_id.is_empty():
		return
	var state: GameState = SimClock.simulation.state if SimClock.simulation != null else null
	_show_drone_photo(state)
	queue_redraw()


## Shows [param world_id] (&"" for a never-reached address): its Drone photo once the Drone
## has taken one and Horizon photography (S02) is done, else the dark frame.
func show_world(world_id: StringName) -> void:
	var state: GameState = SimClock.simulation.state if SimClock.simulation != null else null
	_world_id = world_id
	_photo = null
	_show_drone_photo(state)
	queue_redraw()


## True when a world's picture is drawn (not the generic frame).
func has_picture() -> bool:
	return _photo != null


func _show_drone_photo(state: GameState) -> void:
	if state == null or _world_id.is_empty() or not state.probes.has_photo(_world_id, "wide"):
		return
	if not ResearchPerks.has(state, ResearchPerks.HORIZON_PHOTOGRAPHY):
		return
	_photo = DronePhotoRules.load_saved(_world_id)
	if _photo == null and not _capturing and DroneCamera.can_render() and is_inside_tree():
		_capture(state)


func _capture(state: GameState) -> void:
	var scene: WorldScene = SceneNow.of(state, _world_id)
	var spec: DroneSetSpec = DroneSetBuilder.for_scene(scene) if scene != null else null
	if spec == null:
		return
	var stamp: String = DronePhotoRules.stamp(
		AddressBookText.name_of_world(_world_id, state), ClockPlate.time_text(_wide_tick(state))
	)
	var camera := DroneCamera.new()
	add_child(camera)
	var wanted: StringName = _world_id
	_capturing = true
	var image: Image = await camera.capture(spec, stamp)
	_capturing = false
	camera.queue_free()
	if image == null or not DronePhotoRules.save(wanted, image):
		return
	if wanted == _world_id:
		_photo = ImageTexture.create_from_image(image)
		queue_redraw()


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
