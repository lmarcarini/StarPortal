class_name DroneRecordPhoto
extends TextureRect
## The record's large visual when the Drone's 3D photo is available: the saved picture of the
## world, or one captured now (and saved) the first time the record is opened after the flight.
## Stays hidden, and the caller keeps its 2D frame, when no renderer is available (headless).
## Bible: docs/content/act1-locations.md section 6 (way 1); location-record.md section 4

var _world_id: StringName = &""


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


## Shows the photo of [param scene]'s world stamped with [param stamp] (taken at [param tick]);
## true when a photo is showing now, false when the caller should show its fallback.
## A photo not yet saved is drawn after this returns, and then shown; [param cast] makes the team
## in it (Callable(DroneSetSpec) -> DroneTeam), left out for nobody.
func show_photo(scene: WorldScene, stamp: String, cast: Callable = Callable()) -> bool:
	_world_id = scene.world_id
	var saved: Texture2D = DronePhotoSaver.photo_of(_world_id)
	if saved != null:
		texture = saved
		visible = true
		return true
	visible = false
	if DroneCamera.can_render() and is_inside_tree():
		_capture(scene, stamp, cast)
	return false


func _capture(scene: WorldScene, stamp: String, cast: Callable) -> void:
	var spec: DroneSetSpec = DroneSetBuilder.for_scene(scene)
	if spec == null:
		return
	var camera := DroneCamera.new()
	add_child(camera)
	var wanted: StringName = _world_id
	var team: DroneTeam = cast.call(spec) if cast.is_valid() else null
	var image: Image = await camera.capture(spec, stamp, team)
	camera.queue_free()
	if image == null or not DronePhotoSaver.save(wanted, image):
		return
	if wanted == _world_id:
		texture = ImageTexture.create_from_image(image)
		visible = true
