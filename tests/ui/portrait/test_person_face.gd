## Tests for the 3D people's heads: age and brows reach the face, the lids lie over the eyes
## and the glasses over the skin on any face, and the collar follows the uniform.
## Bible: docs/content/portraits.md
extends GdUnitTestSuite

const FIELDS: Array[String] = ["military", "science", "engineering", "office", "medicine"]
## Metres round a point of the glasses in which skin counts as beside it.
const BESIDE: float = 0.004
## The head's place in the skeleton (tools/people/base.py).
const HEAD_BONE: int = 4


func _record(sex: String, changes: Dictionary = {}) -> Dictionary:
	var record: Dictionary = AppearanceRules.roll_seeded("face", "office", sex)
	record.merge(changes, true)
	return record


## Different faces that all have [param changes].
func _faces(count: int, changes: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for index: int in count:
		var sex: String = AppearanceRules.SEXES[index % 2]
		var field: String = FIELDS[index % FIELDS.size()]
		var record: Dictionary = AppearanceRules.roll_seeded("face %d" % index, field, sex)
		record.merge(changes, true)
		out.append(record)
	return out


## The pieces of the model for [param record] at the level [param detail]: name to mesh.
func _models(record: Dictionary, detail: String = PersonLook.NEAR) -> Dictionary[String, ArrayMesh]:
	var path: String = PersonLook.model_path(record, detail)
	var model: Node = auto_free((load(path) as PackedScene).instantiate())
	var out: Dictionary[String, ArrayMesh] = {}
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		out[String(node.name)] = (node as MeshInstance3D).mesh as ArrayMesh
	return out


func test_the_lids_lie_over_the_eyes_of_every_face() -> void:
	for detail: String in [PersonLook.NEAR, PersonLook.HALL]:
		for record: Dictionary in _faces(12):
			var made: Dictionary = PersonMesh._joined(record, _models(record, detail), detail)
			var skin: PersonMesh.Joined = made["skin"]
			var balls: PersonMesh.Joined = made["eyes"]
			for middle: Vector3 in PersonEyes.of(balls.points)._middles:
				for point: Vector3 in skin.points:
					var away: float = point.distance_to(middle)
					if point.z > middle.z and away > PersonEyes.BALL * 0.6:
						assert_float(away).is_greater(PersonEyes.BALL)


func test_the_glasses_are_clear_of_the_skin() -> void:
	for record: Dictionary in _faces(16, {"accessory": "glasses"}):
		var made: Dictionary = PersonMesh._joined(record, _models(record), PersonLook.NEAR)
		var skin: PersonMesh.Joined = made["skin"]
		var worn: PersonMesh.Joined = made["wear"]
		assert_int(worn.points.size()).is_greater(0)
		var balls: PersonMesh.Joined = made["eyes"]
		var eye: float = PersonEyes.of(balls.points)._middles[0].z
		var before: Array[Vector3] = []
		for point: Vector3 in skin.points:
			if point.z > eye:
				before.append(point)
		for at: int in range(0, worn.points.size(), 7):
			var rim: Vector3 = worn.points[at]
			if rim.z < eye + PersonEyes.BALL * 0.5:
				continue
			for point: Vector3 in before:
				if absf(point.x - rim.x) + absf(point.y - rim.y) < BESIDE:
					var text: String = "%s at %s: %s" % [point, rim, record]
					assert_float(point.z).override_failure_message(text).is_less(rim.z + 0.002)


func test_a_beard_moves_with_the_skin_it_grows_on() -> void:
	for detail: String in [PersonLook.NEAR, PersonLook.HALL, PersonLook.FAR]:
		var models: Dictionary[String, ArrayMesh] = _models(_record("male"), detail)
		var skin: Array = models["head"].surface_get_arrays(0)
		var spots: PackedVector3Array = skin[Mesh.ARRAY_VERTEX]
		for piece: String in ["beard_beard", "beard_moustache"]:
			var hair: Array = models[piece].surface_get_arrays(0)
			var points: PackedVector3Array = hair[Mesh.ARRAY_VERTEX]
			for at: int in range(0, points.size(), 97):
				var near: int = 0
				for i: int in spots.size():
					if (
						spots[i].distance_squared_to(points[at])
						< spots[near].distance_squared_to(points[at])
					):
						near = i
				assert_float(_pull(hair, at)).is_equal_approx(_pull(skin, near), 0.25)


## How much the point [param at] of a surface follows the head.
func _pull(surface: Array, at: int) -> float:
	var bones: PackedInt32Array = surface[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = surface[Mesh.ARRAY_WEIGHTS]
	var out: float = 0.0
	for slot: int in range(at * 4, at * 4 + 4):
		if bones[slot] == HEAD_BONE:
			out += weights[slot]
	return out


func test_people_of_one_record_have_brows_of_different_shapes() -> void:
	for brows: String in AppearanceRules.BROWS:
		var seen: Dictionary[String, bool] = {}
		for record: Dictionary in _faces(20, {"brows": brows}):
			for piece: String in PersonLook.pieces(record, PersonLook.NEAR)["hair"]:
				if piece.begins_with("brows_"):
					seen[piece] = true
		assert_int(seen.size()).is_greater(1)


func test_age_reaches_the_skin() -> void:
	var young: Dictionary = _record("male", {"age": "young"})
	var old: Dictionary = _record("male", {"age": "older"})
	assert_float(PersonLook.marks(old)["folds"]).is_greater(PersonLook.marks(young)["folds"])
	var younger: float = PersonLook.shapes(young).get("face_older", 0.0)
	assert_float(PersonLook.shapes(old)["face_older"]).is_greater(younger)


func test_a_bald_head_shows_less_hair_on_the_skin_than_a_clipped_one() -> void:
	var bald: float = PersonLook.scalp(_record("male", {"hair": "bald"}))
	var clipped: float = PersonLook.scalp(_record("male", {"hair": "buzz"}))
	var usual: float = PersonLook.scalp(_record("male", {"hair": "side"}))
	assert_float(bald).is_less(clipped)
	assert_float(clipped).is_less(usual)


func test_every_portrait_has_a_collar_and_its_paint() -> void:
	for record: Dictionary in _faces(12):
		var pieces: Dictionary[String, ArrayMesh] = _models(record)
		assert_array(pieces.keys()).contains(["collar_%s" % PersonLook.collar(record)])
		for picture: String in ["a", "b", "c", "d"]:
			assert_bool(ResourceLoader.exists(PersonLook.face_path(record, picture))).is_true()


func test_a_portrait_is_made_of_the_studio_s_materials() -> void:
	var record: Dictionary = _record("female")
	var mesh: ArrayMesh = PersonMesh.build(record, _models(record), PersonLook.NEAR)
	var shaders: Array[Shader] = []
	for surface: int in mesh.get_surface_count():
		shaders.append((mesh.surface_get_material(surface) as ShaderMaterial).shader)
	assert_array(shaders).contains([PersonStudioLook.SKIN, PersonStudioLook.CLOTH])
	assert_array(shaders).contains([PersonStudioLook.EYES, PersonStudioLook.HAIR])
