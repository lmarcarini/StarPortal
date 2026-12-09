class_name DronePhotoRules
extends RefCounted
## Pure rules of the Drone's photo: its size, the timestamp text and where the saved picture
## lives. The set is the same every time (DroneSetBuilder), so a saved photo is a cache of what
## a re-render would give, never part of a save game.
## Bible: docs/content/act1-locations.md section 6 (way 1)

## The photo's size in pixels: low resolution, like the security cameras.
const SIZE: Vector2i = Vector2i(320, 240)
## Folder of saved photos.
const FOLDER: String = "user://drone_photos"
## Changes when the set's look changes, so older saved photos are drawn again.
const LOOK_VERSION: int = 3


## The text stamped on a photo: "DRONE  <world name>  REC <time>".
static func stamp(world_name: String, time_text: String) -> String:
	return "DRONE  %s\nREC %s" % [world_name, time_text]


## Path of the saved photo of [param world_id].
static func path_of(world_id: StringName) -> String:
	return "%s/%s_v%d.png" % [FOLDER, String(world_id).validate_filename(), LOOK_VERSION]


## True when a photo of [param world_id] has been saved.
static func has_saved(world_id: StringName) -> bool:
	return FileAccess.file_exists(path_of(world_id))


## Saves [param image] as the photo of [param world_id]; true on success.
static func save(world_id: StringName, image: Image) -> bool:
	if image == null or image.is_empty():
		return false
	DirAccess.make_dir_recursive_absolute(FOLDER)
	return image.save_png(path_of(world_id)) == OK


## Loads the saved photo of [param world_id] as a texture; null when there is none.
static func load_saved(world_id: StringName) -> Texture2D:
	if not has_saved(world_id):
		return null
	var image: Image = Image.load_from_file(path_of(world_id))
	return ImageTexture.create_from_image(image) if image != null else null
