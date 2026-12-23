class_name DroneAssets
extends RefCounted
## The shaders and ground textures of the Drone's sets, kept once loaded. The engine drops a
## resource nothing holds, so without this every flight would load them and prepare the graphics
## card again when the last one's set is freed (the pause of a second flight).
## Bible: docs/content/act1-locations.md section 6 (way 1)

static var _kept: Dictionary[String, Resource] = {}


## The shader at [param path].
static func shader(path: String) -> Shader:
	return _load(path) as Shader


## The texture at [param path].
static func texture(path: String) -> Texture2D:
	return _load(path) as Texture2D


## True when [param path] is loaded and kept.
static func is_kept(path: String) -> bool:
	return _kept.has(path)


static func _load(path: String) -> Resource:
	if not _kept.has(path):
		_kept[path] = load(path)
	return _kept[path]
