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

var _surfaces: Dictionary[String, PersonMesh.Joined] = {}
var _task: int = -1


## Starts on [param who] at the level of detail [param level]; null while their model or its
## pictures are not there yet (ask again on a later frame).
static func start(who: Dictionary, level: String) -> PersonJob:
	sweep()
	var path: String = PersonLook.model_path(who, level)
	var has_paints: bool = PersonPaints.prepare()
	if not PersonPieces.prepare(path) or not has_paints:
		return null
	var job: PersonJob = _make(who, level)
	job._task = WorkerThreadPool.add_task(job._work, false, "Person")
	_running.append(job)
	return job


## The same, finished before it returns.
static func at_once(who: Dictionary, level: String) -> PersonJob:
	var job: PersonJob = _make(who, level)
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


## The person's mesh with its materials.
func mesh() -> ArrayMesh:
	_collect()
	return PersonMesh.finish(_surfaces, record, detail)


static func _make(who: Dictionary, level: String) -> PersonJob:
	var job := PersonJob.new()
	job.record = who.duplicate()
	job.detail = level
	job.pieces = PersonPieces.of(PersonLook.model_path(who, level))
	return job


func _work() -> void:
	_surfaces = PersonMesh.shape(record, pieces.by_name, detail)


func _collect() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_running.erase(self)
