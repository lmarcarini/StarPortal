class_name PersonPaints
extends RefCounted
## The pictures the 3D people are painted with, loaded on another thread and kept for the rest of
## the run: without anybody holding them, each new person would read them from the disk again.
## Bible: docs/content/portraits.md ("3D people")

const FOLDER: String = "res://art/3d/people/"
const UNIFORMS: Array[String] = ["coat", "plain", "shirt", "suit", "tunic", "vest", "zipped"]
const FRONTS: Array[String] = [
	"blazer", "coat", "plain", "shirt", "suit", "tunic", "vest", "zipped"
]

static var _kept: Dictionary[String, Texture2D] = {}
static var _asked: Dictionary[String, bool] = {}


## The paths of every picture.
static func all_paths() -> Array[String]:
	var out: Array[String] = []
	for sex: String in AppearanceRules.SEXES:
		for picture: String in ["a", "b", "c", "d"]:
			out.append(PersonLook.face_path({"sex": sex}, picture))
	for uniform: String in UNIFORMS:
		out.append(FOLDER + "uniform_%s.png" % uniform)
	for front: String in FRONTS:
		out.append(FOLDER + "front_%s.png" % front)
	out.append_array(AlienInks.grain_paths())
	return out


## Asks for every picture; true once all are kept. Call it again on a later frame until then.
static func prepare() -> bool:
	var is_whole: bool = true
	for path: String in all_paths():
		if _kept.has(path):
			continue
		if not _asked.has(path):
			_asked[path] = true
			ResourceLoader.load_threaded_request(path)
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			is_whole = false
			continue
		_kept[path] = ResourceLoader.load_threaded_get(path) as Texture2D
	return is_whole


## The picture at [param path], loaded now if it is not kept yet.
static func of(path: String) -> Texture2D:
	if not _kept.has(path):
		_kept[path] = load(path) as Texture2D
	return _kept[path]
