class_name GroundPhotoStrip
extends VBoxContainer
## The ground photos in the location record, under the Drone's: for each trip whose team came
## home with them (newest first, at most SHOWN_TRIPS) a row with the trip's photo and its
## landmark close-up, captioned with the team number. The pictures are drawn from the set of
## the world and the page's pose index (DroneGroundPose), saved as a cache the first time, and
## drawn again when the cache is gone. Without a renderer (headless) a row shows a text line
## instead. Reads state only.
## Bible: docs/content/act1-locations.md section 6 (ground photos); location-record.md section 5

## Trips shown, newest first.
const SHOWN_TRIPS: int = 3
## Size of one photo on screen (the photo's 4:3).
const PHOTO_SIZE: Vector2 = Vector2(228, 171)

var _world_id: StringName = &""
## Changes with every show, so a photo drawn for an older show is not placed in a newer one.
var _generation: int = 0
var _captions: PackedStringArray = []
var _facts: WorldFacts = null


func _init() -> void:
	add_theme_constant_override(&"separation", 6)
	visible = false


## Shows the ground photos of the trips to [param world_id] in [param state]; hides the strip
## when there are none.
func show_world(state: GameState, world_id: StringName) -> void:
	_world_id = world_id
	_generation += 1
	_captions = []
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var pages: Array[TripPage] = pages_with_photos(state, world_id)
	visible = not pages.is_empty()
	if pages.is_empty():
		return
	var title := _label(tr(&"RECORD_GROUND_PHOTOS"))
	title.add_theme_font_size_override(&"font_size", 18)
	title.add_theme_color_override(&"font_color", RefPaint.AMBER)
	add_child(title)
	_facts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	for page: TripPage in pages:
		_add_trip(state, page)


## The pages of [param world_id] that have ground photos, newest first, at most SHOWN_TRIPS.
static func pages_with_photos(state: GameState, world_id: StringName) -> Array[TripPage]:
	var found: Array[TripPage] = []
	var all: Array[TripPage] = TripPages.of_world(state, world_id)
	for index: int in range(all.size() - 1, -1, -1):
		if all[index].has_photos() and found.size() < SHOWN_TRIPS:
			found.append(all[index])
	return found


## The captions shown, in order ("Team T-2 · trip", "Team T-2 · landmark", or the one line of a
## row that cannot draw).
func get_captions() -> PackedStringArray:
	return _captions


func _add_trip(state: GameState, page: TripPage) -> void:
	if _facts == null or not DroneCamera.can_render() or not is_inside_tree():
		var line: String = tr(&"RECORD_GROUND_PENDING").format({"n": page.number})
		_captions.append(line)
		var note := _label(line)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(note)
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	add_child(row)
	for close_up: bool in [false, true]:
		var key: StringName = &"RECORD_GROUND_LANDMARK" if close_up else &"RECORD_GROUND_TRIP"
		var caption: String = tr(key).format({"n": page.number})
		_captions.append(caption)
		var cell := VBoxContainer.new()
		var photo := TextureRect.new()
		photo.custom_minimum_size = PHOTO_SIZE
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		photo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cell.add_child(photo)
		cell.add_child(_label(caption))
		row.add_child(cell)
		_fill(photo, page, close_up, _stamp(state, page))


## Puts the photo into [param photo]: the saved one, or one drawn now and saved.
func _fill(photo: TextureRect, page: TripPage, close_up: bool, stamp: String) -> void:
	var path: String = DronePhotoRules.ground_path(page.world_id, page.photo_pose, close_up)
	var saved: Texture2D = DronePhotoRules.load_at(path)
	if saved != null:
		photo.texture = saved
		return
	var generation: int = _generation
	var spec: DroneSetSpec = (
		DroneGroundPose.landmark(_facts, page.photo_pose)
		if close_up
		else DroneGroundPose.trip(_facts, page.photo_pose)
	)
	var camera := DroneCamera.new()
	add_child(camera)
	var image: Image = await camera.capture(spec, stamp)
	camera.queue_free()
	if image == null or not DronePhotoRules.save_at(path, image):
		return
	if generation == _generation and is_instance_valid(photo):
		photo.texture = ImageTexture.create_from_image(image)


func _stamp(state: GameState, page: TripPage) -> String:
	var world_name: String = AddressBookText.name_of_world(page.world_id, state)
	return DronePhotoRules.ground_stamp(
		world_name, page.number, ClockPlate.time_text(page.ended_tick)
	)


func _label(text: String) -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	return label
