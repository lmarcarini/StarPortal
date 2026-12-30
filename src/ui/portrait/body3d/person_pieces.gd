class_name PersonPieces
extends RefCounted
## The pieces of the 3D people's models as plain arrays, read once and kept, so that people can be
## put together on another thread ([PersonJob]) without asking the graphics card. The models are
## loaded on another thread and their pieces read a few a frame, so nothing on the screen stops.
## Bible: docs/content/portraits.md ("3D people")

## Milliseconds a frame spent reading pieces.
const BUDGET_MS: float = 5.0

## The pieces of each model read, by the model's path.
static var _kept: Dictionary[String, PersonPieces] = {}
static var _reading: Dictionary[String, PersonPieces] = {}

## The pieces by name.
var by_name: Dictionary[String, Piece] = {}

var _scene: PackedScene = null
## The meshes not read yet, by piece.
var _left: Dictionary[String, ArrayMesh] = {}


## The paths of every model: both sexes at every level of detail.
static func all_paths() -> Array[String]:
	var out: Array[String] = []
	for detail: String in [PersonLook.HALL, PersonLook.FAR, PersonLook.NEAR]:
		for sex: String in AppearanceRules.SEXES:
			out.append(PersonLook.model_path({"sex": sex}, detail))
	return out


## Asks for the model at [param path] and reads a little more of it; true once all of it is kept.
## Call it again on a later frame until then.
static func prepare(path: String) -> bool:
	if _kept.has(path):
		return true
	if not _reading.has(path):
		_reading[path] = PersonPieces.new()
		ResourceLoader.load_threaded_request(path)
	var reading: PersonPieces = _reading[path]
	if reading._scene == null:
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		reading._open(ResourceLoader.load_threaded_get(path) as PackedScene)
	if not reading._read(BUDGET_MS):
		return false
	_finish(path, reading)
	return true


## The pieces of the model at [param path], read now if they are not kept yet.
static func of(path: String) -> PersonPieces:
	if _kept.has(path):
		return _kept[path]
	var reading: PersonPieces = _reading.get(path, PersonPieces.new())
	if reading._scene == null:
		reading._open(load(path) as PackedScene)
	reading._read(INF)
	_finish(path, reading)
	return reading


## A new copy of the model, to be stripped of its pieces.
func instantiate() -> Node3D:
	return _scene.instantiate() as Node3D


static func _finish(path: String, reading: PersonPieces) -> void:
	_kept[path] = reading
	_reading.erase(path)


func _open(scene: PackedScene) -> void:
	_scene = scene
	var model: Node = scene.instantiate()
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		_left[String(node.name)] = (node as MeshInstance3D).mesh as ArrayMesh
	model.free()


## Reads pieces for at most [param budget] milliseconds; true when none is left.
func _read(budget: float) -> bool:
	var began: int = Time.get_ticks_usec()
	for piece: String in _left.keys():
		by_name[piece] = Piece.new(_left[piece])
		_left.erase(piece)
		if Time.get_ticks_usec() - began > budget * 1000.0:
			return _left.is_empty()
	return true


## One piece: its surface's arrays, and those of each shape it can be pushed to.
class Piece:
	extends RefCounted

	var arrays: Array = []
	var shapes: Dictionary[String, Array] = {}
	## True when a shape's arrays hold places, false when they hold how far to go.
	var is_whole: bool = false

	func _init(mesh: ArrayMesh) -> void:
		arrays = mesh.surface_get_arrays(0)
		is_whole = mesh.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED
		var kept: Array[Array] = mesh.surface_get_blend_shape_arrays(0)
		for index: int in kept.size():
			var shape: Array = kept[index]
			shapes[String(mesh.get_blend_shape_name(index))] = [
				shape[Mesh.ARRAY_VERTEX], shape[Mesh.ARRAY_NORMAL]
			]
