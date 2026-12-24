class_name DronePhotoSaver
extends RefCounted
## Saves the Drone's photos off the main thread: packing one as a PNG takes long enough to stop
## the picture mid-flight. Until the file is written the photo is read from memory, so a record
## opened at once shows it. Call from the main thread only.
## Bible: docs/content/act1-locations.md section 6 (way 1)

## Photos being written, and the task writing each.
static var _images: Dictionary[StringName, Image] = {}
static var _tasks: Dictionary[StringName, int] = {}


## Reads and writes the photos of the game with [param base_seed] from now on, once the photos
## of the game before it are written.
static func set_game(base_seed: int) -> void:
	for world_id: StringName in _tasks.keys():
		wait(world_id)
	DronePhotoRules.game_seed = base_seed


## Starts saving [param image] as the photo of [param world_id]; false when there is no image.
static func save(world_id: StringName, image: Image) -> bool:
	if image == null or image.is_empty():
		return false
	wait(world_id)
	_images[world_id] = image
	_tasks[world_id] = WorkerThreadPool.add_task(DronePhotoRules.save.bind(world_id, image))
	return true


## The photo of [param world_id], from memory while it is being written; null when there is none.
static func photo_of(world_id: StringName) -> Texture2D:
	if is_saving(world_id):
		return ImageTexture.create_from_image(_images[world_id])
	return DronePhotoRules.load_saved(world_id)


## True while the photo of [param world_id] is being written.
static func is_saving(world_id: StringName) -> bool:
	if _tasks.has(world_id) and WorkerThreadPool.is_task_completed(_tasks[world_id]):
		wait(world_id)
	return _tasks.has(world_id)


## Waits until the photo of [param world_id] is written (at once when none is).
static func wait(world_id: StringName) -> void:
	if not _tasks.has(world_id):
		return
	WorkerThreadPool.wait_for_task_completion(_tasks[world_id])
	_tasks.erase(world_id)
	_images.erase(world_id)


## Removes the photo of [param world_id], also one still being written.
static func remove(world_id: StringName) -> void:
	wait(world_id)
	if DronePhotoRules.has_saved(world_id):
		DirAccess.remove_absolute(DronePhotoRules.path_of(world_id))
