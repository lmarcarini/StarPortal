class_name PersonJob
extends RefCounted
## One 3D person being put together on another thread: the shapes are pushed and joined there, and
## only the finished mesh is handed to the graphics card on the main one ([method mesh]).
## Bible: docs/content/portraits.md ("3D people")

## Jobs still on the other thread, kept alive until they are done even when nobody waits.
static var _running: Array[PersonJob] = []

var record: Dictionary = {}
var detail: String = PersonLook.HALL
var pieces: PersonPieces = null
## True for a portrait whose face moves: what moves is a mesh of its own ([method face]).
var is_live: bool = false

var _surfaces: Dictionary[String, PersonMesh.Joined] = {}
## The shapes of each surface that moves, for a live face.
var _moves: Dictionary[String, Array] = {}
## The pieces of every model the person is made from.
var _by_name: Dictionary[String, PersonPieces.Piece] = {}
var _task: int = -1


## Starts on [param who] at the level of detail [param level]; null while their model or its
## pictures are not there yet (ask again on a later frame). [param live]: with a face that moves.
static func start(who: Dictionary, level: String, live: bool = false) -> PersonJob:
	sweep()
	var is_whole: bool = PersonPaints.prepare()
	for path: String in _models(who, level):
		is_whole = PersonPieces.prepare(path) and is_whole
	if not is_whole:
		return null
	var job: PersonJob = _make(who, level)
	job.is_live = live
	job._task = WorkerThreadPool.add_task(job._work, false, "Person")
	_running.append(job)
	return job


## The same, finished before it returns.
static func at_once(who: Dictionary, level: String, live: bool = false) -> PersonJob:
	var job: PersonJob = _make(who, level)
	job.is_live = live
	job._work()
	return job


## Lets go of the jobs that are done.
static func sweep() -> void:
	for job: PersonJob in _running.duplicate():
		if job.is_done():
			job._collect()


## True once [method mesh] does not have to wait.
func is_done() -> bool:
	return _task < 0 or WorkerThreadPool.is_task_completed(_task)


## The person's mesh with its materials; of a live one, what does not move.
func mesh() -> ArrayMesh:
	_collect()
	var still: Dictionary[String, PersonMesh.Joined] = _surfaces.duplicate()
	for material: String in _moves:
		still.erase(material)
	return PersonMesh.finish(still, record, detail)


## The moving part of a live person, with the shapes of [FaceMoves]; null for any other.
func face() -> ArrayMesh:
	_collect()
	if _moves.is_empty():
		return null
	var moving: Dictionary[String, PersonMesh.Joined] = {}
	for material: String in _moves:
		moving[material] = _surfaces[material]
	return PersonMesh.finish(moving, record, detail, _moves)


static func _make(who: Dictionary, level: String) -> PersonJob:
	var job := PersonJob.new()
	job.record = who.duplicate()
	job.detail = level
	var paths: Array[String] = _models(who, level)
	job.pieces = PersonPieces.of(paths[0])
	job._by_name = job.pieces.by_name
	for path: String in paths.slice(1):
		# Clothes may bring a piece in place of the staff's.
		job._by_name = job._by_name.merged(PersonPieces.of(path).by_name, true)
	return job


## The paths of the models [param who] is put together from; the first has the skeleton.
static func _models(who: Dictionary, level: String) -> Array[String]:
	var out: Array[String] = [PersonLook.model_path(who, level)]
	if KindredFigure.has(who):
		out.append(KindredFigure.model_path(who, level))
	return out


func _work() -> void:
	_surfaces = PersonMesh.shape(record, _by_name, detail, is_live)
	if not is_live:
		return
	var marks: FaceMarks = FaceMarks.of(record, _surfaces["skin"], _by_name)
	var sides: Dictionary[String, PackedByteArray] = {}
	if marks.is_human:
		_surfaces["mouth"] = FaceMouth.make(_surfaces["skin"], marks)
		sides["mouth"] = FaceMouth.sides()
		# The head is the first piece of the skin.
		sides["skin"] = FaceMoves.sides_of(_by_name["head"], FaceMarks.neutral(record))
	var moves: FaceMoves = FaceMoves.of(marks, _surfaces["skin"].points)
	for material: String in PersonMesh.LIVE:
		if _surfaces.has(material) and not _surfaces[material].points.is_empty():
			var known: PackedByteArray = sides.get(material, PackedByteArray())
			_moves[material] = moves.shapes(
				_surfaces[material].arrays(), material != "face_hair", known
			)


func _collect() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_running.erase(self)
