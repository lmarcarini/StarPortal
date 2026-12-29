## Tests for the 3D portraits: a head takes the drawn head's proportions, the record's age and scar
## reach the skin, and the skin stays inside the clothes.
## Bible: docs/content/portraits.md
extends GdUnitTestSuite

## Metres a landmark may be off.
const CLOSE: float = 0.004


func _record(sex: String, changes: Dictionary = {}) -> Dictionary:
	var record: Dictionary = AppearanceRules.roll_seeded("face", "office", sex)
	record.merge(changes, true)
	return record


## The pieces of the near model for [param record]: name to mesh.
func _models(record: Dictionary) -> Dictionary[String, ArrayMesh]:
	var path: String = PersonLook.model_path(record, PersonLook.NEAR)
	var model: Node = auto_free((load(path) as PackedScene).instantiate())
	var out: Dictionary[String, ArrayMesh] = {}
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		out[String(node.name)] = (node as MeshInstance3D).mesh as ArrayMesh
	return out


func _points(mesh: ArrayMesh, surface: int = 0) -> PackedVector3Array:
	return mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]


func test_a_head_takes_the_drawn_proportions() -> void:
	for sex: String in AppearanceRules.SEXES:
		var record: Dictionary = _record(sex)
		var models: Dictionary[String, ArrayMesh] = _models(record)
		var head: PackedVector3Array = _points(models["head"])
		var uvs: PackedVector2Array = models["head"].surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var eyes: PackedVector3Array = _points(models["eyes"])
		var face: PersonFace = PersonFace.make(record, head, uvs, eyes)
		var drawn: PortraitHead = PortraitCanvas.new(record).head
		var pixel: float = PersonFace.PIXEL[drawn.female]
		var eye: float = 0.0
		for point: Vector3 in eyes:
			eye += point.y / eyes.size()
		var wanted: float = (drawn.chin - PortraitHead.EYE) * pixel
		assert_float(eye - face.chin()).is_equal_approx(wanted, CLOSE)


func test_a_head_is_moved_without_folding_over() -> void:
	var record: Dictionary = _record("male")
	var models: Dictionary[String, ArrayMesh] = _models(record)
	var uvs: PackedVector2Array = models["head"].surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var head: PackedVector3Array = _points(models["head"])
	var face: PersonFace = PersonFace.make(record, head, uvs, _points(models["eyes"]))
	var line := PackedVector3Array()
	var facing := PackedVector3Array()
	for step: int in 60:
		line.append(Vector3(0.0, 1.4 + step * 0.008, 0.1))
		facing.append(Vector3.BACK)
	face.move(line, facing)
	for step: int in range(1, line.size()):
		assert_float(line[step].y).is_greater(line[step - 1].y)


func test_age_and_scar_reach_the_skin() -> void:
	var young: Dictionary[String, float] = PersonLook.marks(_record("male", {"age": "young"}))
	var old: Dictionary[String, float] = PersonLook.marks(_record("male", {"age": "older"}))
	assert_float(old["folds"]).is_greater(young["folds"])
	var scarred: Dictionary = _record("male", {"accessory": "scar"})
	assert_float(PersonLook.marks(scarred)["scar"]).is_greater(0.0)


func test_a_portrait_uses_the_drawn_tones() -> void:
	var record: Dictionary = _record("female")
	var mesh: ArrayMesh = PersonMesh.build(record, _models(record), PersonLook.NEAR)
	var skins: int = 0
	for surface: int in mesh.get_surface_count():
		var made := mesh.surface_get_material(surface) as ShaderMaterial
		if made.shader == PersonStudioLook.SKIN:
			skins += 1
			var tones: PackedVector3Array = made.get_shader_parameter(&"tones")
			assert_int(tones.size()).is_equal(8)
			assert_object(made.next_pass).is_not_null()
	assert_int(skins).is_equal(1)


func test_shoulders_of_skin_stay_under_the_clothes() -> void:
	var record: Dictionary = _record("male")
	var mesh: ArrayMesh = PersonMesh.build(record, _models(record), PersonLook.NEAR)
	for surface: int in mesh.get_surface_count():
		var made := mesh.surface_get_material(surface) as ShaderMaterial
		if made.shader != PersonStudioLook.SKIN:
			continue
		var points: PackedVector3Array = _points(mesh, surface)
		var low: float = INF
		for point: Vector3 in points:
			low = minf(low, point.y)
		for point: Vector3 in points:
			if point.y < low + 0.03:
				assert_float(absf(point.x)).is_less_equal(PersonMesh.NECK_HALF * 1.25)
