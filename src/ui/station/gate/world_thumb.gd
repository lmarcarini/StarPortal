class_name WorldThumb
extends Control
## A small picture of a world for a destination card: its sky and ground from the horizon
## photo's rules once the base has seen it through the gate and Horizon photography (S02) is
## done, else a generic dark frame with the Ring's mark.
## With [member drone_only] (the team report and the Office's field reports, owner 2026-12-17)
## the picture is the Drone's photo of the world, cropped to fill, and nothing else: the dark
## frame until the Drone has photographed it. A photo not yet saved is drawn and saved here.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Destinations)

## Show only the Drone's photo (never the horizon picture).
var drone_only: bool = false

var _params: HorizonPhotoRules.Params = null
var _photo: Texture2D = null
var _world_id: StringName = &""
var _capturing: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(120, 68)


func _enter_tree() -> void:
	if not drone_only or _photo != null or _world_id.is_empty():
		return
	var state: GameState = SimClock.simulation.state if SimClock.simulation != null else null
	_show_drone_photo(state)
	queue_redraw()


## Shows [param world_id] (&"" for a never-reached address). The picture needs Horizon
## photography (S02); before it every world shows the dark frame. With [member drone_only] it
## needs the Drone's wide photo instead.
func show_world(world_id: StringName) -> void:
	var state: GameState = SimClock.simulation.state if SimClock.simulation != null else null
	_world_id = world_id
	_params = null
	_photo = null
	if drone_only:
		_show_drone_photo(state)
		queue_redraw()
		return
	var photographed: bool = ResearchPerks.has(state, ResearchPerks.HORIZON_PHOTOGRAPHY)
	if not world_id.is_empty() and photographed:
		_params = HorizonPhotoRules.params_for(world_id)
	queue_redraw()


## True when a world's picture is drawn (not the generic frame).
func has_picture() -> bool:
	return _params != null or _photo != null


func _show_drone_photo(state: GameState) -> void:
	if state == null or _world_id.is_empty() or not state.probes.has_photo(_world_id, "wide"):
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
	if wanted == _world_id and drone_only:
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
	if _params == null:
		draw_rect(r, Color("#1b1c1a"))
		HardwareIcons.draw(self, &"gate", Rect2(size * 0.3, size * 0.4), Color("#4a4740"))
		return
	var horizon_y: float = size.y * _params.horizon
	var sky: PackedColorArray = PackedColorArray(
		[_params.sky_top, _params.sky_top, _params.sky_bottom, _params.sky_bottom]
	)
	var sky_pts: PackedVector2Array = PackedVector2Array(
		[Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, horizon_y), Vector2(0, horizon_y)]
	)
	draw_polygon(sky_pts, sky)
	draw_rect(Rect2(0, horizon_y, size.x, size.y - horizon_y), _params.ground)
	for sun: Vector3 in _params.suns:
		draw_circle(Vector2(sun.x, sun.y) * size, maxf(2.0, sun.z * size.y), _params.sun_color)


## The part of a [param source]-sized picture that fills this control without stretching.
func _cover_region(source: Vector2) -> Rect2:
	if size.x <= 0.0 or size.y <= 0.0:
		return Rect2(Vector2.ZERO, source)
	var scale: float = maxf(size.x / source.x, size.y / source.y)
	var shown: Vector2 = size / scale
	return Rect2((source - shown) * 0.5, shown)
