class_name DronePhotoRules
extends RefCounted
## Pure rules of the Drone's photo: its size, the timestamp text and where the saved picture
## lives. The set is the same every time (DroneSetBuilder), so a saved photo is a cache of what
## a re-render would give, never part of a save game.
## Bible: docs/content/act1-locations.md section 6 (way 1)

## The photo's and the live feed's size in pixels (16:9; the feed is this picture, scaled to the
## screen).
const SIZE: Vector2i = Vector2i(1280, 720)
## Folder of saved photos.
const FOLDER: String = "user://drone_photos"
## Changes when the set's look changes, so older saved photos are drawn again.
const LOOK_VERSION: int = 11

## Seed of the game being played, part of every file name: two games use the same world ids for
## different places. Set it through DronePhotoSaver.set_game().
static var game_seed: int = 0


## The text stamped on a photo: "DRONE  <world name>  REC <time>".
static func stamp(world_name: String, time_text: String) -> String:
	return "DRONE  %s\nREC %s" % [world_name, time_text]


## The text stamped on a team's ground photo: "T-<team>  <world name>\nREC <time>".
static func ground_stamp(world_name: String, team: int, time_text: String) -> String:
	return "T-%d  %s\nREC %s" % [team, world_name, time_text]


## Path of the saved photo of [param world_id].
static func path_of(world_id: StringName) -> String:
	return "%s_v%d.png" % [_stem(world_id), LOOK_VERSION]


## Path of the saved ground photo of [param world_id]: the one of trip [param pose] ([param
## close_up] false) or the landmark close-up of that trip.
static func ground_path(world_id: StringName, pose: int, close_up: bool) -> String:
	var kind: String = "land" if close_up else "trip"
	return "%s_g%d_%s_v%d.png" % [_stem(world_id), pose, kind, LOOK_VERSION]


# How every file name of [param world_id]'s photos in this game begins, with the folder.
static func _stem(world_id: StringName) -> String:
	return "%s/%d_%s" % [FOLDER, game_seed, String(world_id).validate_filename()]


## Saves [param image] at [param path]; true on success.
static func save_at(path: String, image: Image) -> bool:
	if image == null or image.is_empty():
		return false
	DirAccess.make_dir_recursive_absolute(FOLDER)
	return image.save_png(path) == OK


## Loads the saved picture at [param path] as a texture; null when there is none.
static func load_at(path: String) -> Texture2D:
	if not FileAccess.file_exists(path):
		return null
	var image: Image = Image.load_from_file(path)
	return ImageTexture.create_from_image(image) if image != null else null


## True when a photo of [param world_id] has been saved.
static func has_saved(world_id: StringName) -> bool:
	return FileAccess.file_exists(path_of(world_id))


## Saves [param image] as the photo of [param world_id], whole or not at all; true on success.
static func save(world_id: StringName, image: Image) -> bool:
	if image == null or image.is_empty():
		return false
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var part: String = path_of(world_id) + ".part"
	if image.save_png(part) != OK:
		return false
	return DirAccess.rename_absolute(part, path_of(world_id)) == OK


## Loads the saved photo of [param world_id] as a texture; null when there is none.
static func load_saved(world_id: StringName) -> Texture2D:
	if not has_saved(world_id):
		return null
	var image: Image = Image.load_from_file(path_of(world_id))
	return ImageTexture.create_from_image(image) if image != null else null
