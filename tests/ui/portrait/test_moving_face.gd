## Tests for the moving faces of live portraits: the jaw drops and leaves the upper lip, the lids
## close over the eye on any face, every mood has its expression, the mouth follows the voice, and
## reduced motion keeps only the mouth and the expression.
## Bible: docs/content/portraits.md ("Moving faces")
extends GdUnitTestSuite

const LOUD := Vector2(1.0, 0.0)


func _people(count: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for index: int in count:
		var sex: String = AppearanceRules.SEXES[index % 2]
		out.append(AppearanceRules.roll_seeded("moving %d" % index, "science", sex))
	return out


## The shape of [param move] of the skin of [param job], and the skin itself: [before, after].
func _skin(job: PersonJob, move: StringName) -> Array[PackedVector3Array]:
	var mesh: ArrayMesh = job.face()
	var before: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var shape: Array = mesh.surface_get_blend_shape_arrays(0)[FaceMoves.NAMES.find(move)]
	var after: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
	return [before, after]


func _marks(job: PersonJob) -> FaceMarks:
	return FaceMarks.of(job.record, job._surfaces["skin"], job._by_name)


func test_the_jaw_drops_and_the_upper_lip_stays() -> void:
	for record: Dictionary in _people(4):
		var job: PersonJob = PersonJob.at_once(record, PersonLook.NEAR, true)
		var marks: FaceMarks = _marks(job)
		var skin: Array[PackedVector3Array] = _skin(job, &"jaw")
		for i: int in skin[0].size():
			var down: float = skin[0][i].y - skin[1][i].y
			if skin[0][i].distance_to(marks.chin) < 0.004:
				assert_float(down).is_greater(0.008)
			elif skin[0][i].y > marks.middle.y + 0.006:
				assert_float(down).is_less(0.0001)


func test_the_lids_close_over_the_eye() -> void:
	var records: Array[Dictionary] = _people(4)
	records.append(AlienLook.roll("ossar", "warden", "a"))
	for record: Dictionary in records:
		var job: PersonJob = PersonJob.at_once(record, PersonLook.NEAR, true)
		var marks: FaceMarks = _marks(job)
		var corners: PackedInt32Array = job._surfaces["skin"].arrays()[Mesh.ARRAY_INDEX]
		var skin: Array[PackedVector3Array] = _skin(job, &"blink")
		for side: float in [0.1, 0.3]:
			var way := Vector3(sin(side), -0.05, cos(side))
			assert_bool(_is_covered(skin[0], corners, marks, way)).is_false()
			assert_bool(_is_covered(skin[1], corners, marks, way)).is_true()


## True when skin lies before the left eye, [param way] from its middle.
func _is_covered(
	points: PackedVector3Array, corners: PackedInt32Array, marks: FaceMarks, way: Vector3
) -> bool:
	var near: float = marks.ball * 2.0
	for t: int in range(0, corners.size(), 3):
		var a: Vector3 = points[corners[t]]
		if a.distance_to(marks.eye) > near:
			continue
		var b: Vector3 = points[corners[t + 1]]
		var c: Vector3 = points[corners[t + 2]]
		var hit: Variant = Geometry3D.ray_intersects_triangle(marks.eye, way, a, b, c)
		if hit == null:
			continue
		# The socket's own skin is behind the ball.
		var at: Vector3 = hit
		if at.distance_to(marks.eye) > marks.ball * 0.9:
			return true
	return false


func test_a_person_has_teeth_and_an_alien_a_face_that_moves() -> void:
	var person: PersonJob = PersonJob.at_once(_people(1)[0], PersonLook.NEAR, true)
	person.face()
	assert_bool(person._surfaces.has("mouth")).is_true()
	for who: Array in [["oru", "trader"], ["ossar", "warden"], ["ushen", "tender"]]:
		var people: String = who[0]
		var role: String = who[1]
		var record: Dictionary = AlienLook.roll(people, role, "x")
		var mesh: ArrayMesh = PersonJob.at_once(record, PersonLook.NEAR, true).face()
		assert_int(mesh.get_blend_shape_count()).is_equal(FaceMoves.NAMES.size())
	assert_object(PersonJob.at_once(_people(1)[0], PersonLook.NEAR).face()).is_null()


func test_every_mood_has_an_expression_of_its_own() -> void:
	var seen: Array[Dictionary] = []
	for mood: StringName in ConversationNodeDef.MOODS:
		assert_bool(FaceActing.MOODS.has(mood)).is_true()
		assert_bool(PixelPortrait.LIGHT.has(mood)).is_true()
		var acting: FaceActing = FaceActing.of(1)
		acting.mood = mood
		acting.settle()
		assert_bool(seen.has(acting.moves)).is_false()
		seen.append(acting.moves)


func test_the_mouth_follows_the_voice() -> void:
	var acting: FaceActing = FaceActing.of(1)
	acting.advance(0.1, LOUD)
	assert_float(acting.moves[&"jaw"]).is_greater(0.5)
	acting.advance(0.2, Vector2.ZERO)
	assert_float(acting.moves[&"jaw"]).is_less(0.05)


func test_reduced_motion_keeps_the_mouth_and_the_expression() -> void:
	var acting: FaceActing = FaceActing.of(1)
	acting.is_lively = false
	acting.mood = &"sad"
	for i: int in 200:
		acting.advance(0.05, LOUD)
		assert_bool(acting.is_blinking()).is_false()
	assert_float(acting.breath).is_equal(0.0)
	assert_object(acting.look).is_equal(Vector2.ZERO)
	assert_float(acting.moves[&"jaw"]).is_greater(0.5)
	assert_float(acting.moves[&"grieve"]).is_greater(0.5)


func test_a_lively_face_blinks_and_looks_about() -> void:
	var acting: FaceActing = FaceActing.of(1)
	var blinks: int = 0
	var strays: bool = false
	for i: int in 400:
		acting.advance(0.05, Vector2.ZERO)
		blinks += 1 if acting.is_blinking() else 0
		strays = strays or acting.look.length() > 0.05
	assert_int(blinks).is_between(5, 80)
	assert_bool(strays).is_true()
