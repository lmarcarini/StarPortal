class_name PeopleWarmUp
extends RefCounted
## Gets the 3D people ready while the game loads: reads their models and pictures, puts a woman and
## a man in each view that is drawn once out of sight (ViewWarmUp), so that the graphics card has
## met them in its light, and takes the staff's photographs. Without it the first person in the
## Gate hall stopped the game for a second. Does nothing with 3D people off.
## Bible: docs/bible/technical-architecture.md#signals-and-scenes

## The most photographs taken while loading, and the longest they may take (s); the rest are taken
## when they are first looked at.
const MOST_PHOTOGRAPHS: int = 24
const LONGEST: float = 5.0
## Metres between the two people.
const APART: float = 0.9


## Reads every model and picture, a little a frame.
static func prepare(tree: SceneTree) -> void:
	if not PeopleStyle.is_3d():
		return
	while not _is_prepared():
		await tree.process_frame


## Asks for everything and reads a little of it; true once all is there.
static func _is_prepared() -> bool:
	var is_whole: bool = PersonPaints.prepare()
	var paths: Array[String] = PersonPieces.all_paths()
	paths.append(AlienFigure.model_path(OssarIntruder.record_of(0), PersonLook.HALL))
	for path: String in paths:
		if not PersonPieces.prepare(path):
			return false
	return is_whole


## Puts two people of the level of detail [param detail] under [param parent] (in the tree), their
## feet on [param place] in the world, with two of the Ossar who may raid the hall when [param
## with_ossar], and returns them, to be freed once they were drawn; null with 3D people off.
static func stand_in(
	parent: Node3D, detail: String, place: Vector3, with_ossar: bool = false
) -> Node3D:
	if not PeopleStyle.is_3d():
		return null
	var pair := Node3D.new()
	pair.name = "WarmUpPeople"
	parent.add_child(pair)
	pair.global_position = place
	var records: Array[Dictionary] = []
	for sex: String in AppearanceRules.SEXES:
		var record: Dictionary = AppearanceRules.roll_seeded("warm up", "military", sex)
		record["accessory"] = "glasses"
		records.append(record)
	if with_ossar:
		records.append_array([OssarIntruder.record_of(0), OssarIntruder.record_of(1)])
	for record: Dictionary in records:
		var job: PersonJob = PersonJob.start(record, detail)
		while job == null or not job.is_done():
			await parent.get_tree().process_frame
			if job == null:
				job = PersonJob.start(record, detail)
		var body := StaffBody3D.new()
		body.detail = detail
		pair.add_child(body)
		body.position.x = APART * (pair.get_child_count() - 1.5)
		body.show_job(job)
	return pair


## Where the middle of [param camera]'s picture meets the floor, or a few metres before it.
static func floor_before(camera: Camera3D) -> Vector3:
	var from: Vector3 = camera.global_position
	var way: Vector3 = -camera.global_basis.z
	var met: Variant = Plane(Vector3.UP, 0.0).intersects_ray(from, way)
	return met if met is Vector3 else from + way * 6.0 + Vector3.DOWN


## Takes the photographs of [param staff].
static func photograph(staff: Array[PersonState], tree: SceneTree) -> void:
	for person: PersonState in staff.slice(0, MOST_PHOTOGRAPHS):
		if PeopleStyle.has_photograph(person.appearance):
			PortraitStudio.picture_of(person.appearance, PortraitStudio.Kind.SMALL)
	var until: int = Time.get_ticks_msec() + roundi(LONGEST * 1000.0)
	while PortraitStudio.pending() > 0 and Time.get_ticks_msec() < until:
		await tree.process_frame
