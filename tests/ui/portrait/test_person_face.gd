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


## The pieces of the model for [param record] at the level [param detail]: name to mesh.
func _models(record: Dictionary, detail: String = PersonLook.NEAR) -> Dictionary[String, ArrayMesh]:
	var path: String = PersonLook.model_path(record, detail)
	var model: Node = auto_free((load(path) as PackedScene).instantiate())
	var out: Dictionary[String, ArrayMesh] = {}
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		out[String(node.name)] = (node as MeshInstance3D).mesh as ArrayMesh
	return out


func _points(mesh: ArrayMesh, surface: int = 0) -> PackedVector3Array:
	return mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]


func test_a_head_goes_part_of_the_way_to_the_drawn_proportions() -> void:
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
		var wanted: float = (drawn.chin - PortraitHead.EYE) * pixel * PersonFace.SHORTER.x
		var own: float = eye - PersonFace._height(head, uvs, "chin")
		wanted = lerpf(own, wanted, PersonFace.DRAWN)
		assert_float(eye - face.chin()).is_equal_approx(wanted, CLOSE)


func test_the_plainer_models_get_the_same_outline() -> void:
	for sex: String in AppearanceRules.SEXES:
		var record: Dictionary = _record(sex)
		var near: PersonFace = PersonMesh._face(record, _models(record))
		for detail: String in [PersonLook.HALL, PersonLook.FAR]:
			var plain: PersonFace = PersonMesh._face(record, _models(record, detail))
			for i: int in range(1, near._shares.size() - 1):
				assert_float(plain._shares[i]).is_equal_approx(near._shares[i], 0.12)
			# The base view's head has few points round the nose, a pixel or two high there.
			var off: float = 0.022 if detail == PersonLook.FAR else CLOSE
			for i: int in near._from.size():
				assert_float(plain._from[i]).is_equal_approx(near._from[i], off)


func test_points_along_the_edges_do_not_move_the_landmarks() -> void:
	for sex: String in AppearanceRules.SEXES:
		var record: Dictionary = _record(sex)
		var head := PersonMesh.Joined.new()
		head.add(_models(record)["head"], PersonLook.shapes(record))
		var before: Array[float] = []
		for place: String in PersonFace.PLACES:
			before.append(PersonFace._height(head.points, head.uvs, place))
		head.fill_edges()
		for place: String in PersonFace.PLACES:
			var after: float = PersonFace._height(head.points, head.uvs, place)
			assert_float(after).is_equal(before.pop_front())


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
	assert_int(skins).is_equal(1)


func test_the_neck_stays_inside_the_collar() -> void:
	for index: int in 24:
		var sex: String = AppearanceRules.SEXES[index % 2]
		var fields: Array = AppearanceRules.VARIANTS.keys()
		var field: String = fields[index % fields.size()]
		var record: Dictionary = AppearanceRules.roll_seeded("neck %d" % index, field, sex)
		var mesh: ArrayMesh = PersonMesh.build(record, _models(record), PersonLook.NEAR)
		var cloth: PackedVector3Array = _points(mesh, 0)
		var skin: PackedVector3Array = _points(mesh, 1)
		(
			assert_float(_farthest_out(skin, cloth))
			. override_failure_message("%.4f m out: %s" % [_farthest_out(skin, cloth), record])
			. is_less(0.002)
		)


## How far, in metres, any skin under the collar's edge is outside the cloth beside it.
func _farthest_out(skin: PackedVector3Array, cloth: PackedVector3Array) -> float:
	var line: float = -INF
	for point: Vector3 in cloth:
		line = maxf(line, point.y)
	var front: float = -INF
	var back: float = INF
	for point: Vector3 in skin:
		if absf(point.x) < 0.02 and absf(point.y - line) < 0.025:
			front = maxf(front, point.z)
			back = minf(back, point.z)
	var middle := Vector2(0.0, (front + back) * 0.5)
	var out: float = 0.0
	for side: int in 16:
		var way := Vector2.from_angle(side * TAU / 16.0)
		var rim := Vector2(0.0, -INF)
		for point: Vector3 in cloth:
			var flat := Vector2(point.x, point.z) - middle
			var beside: bool = absf(way.angle_to(flat)) < PI / 12.0
			if beside and flat.length() < PersonCollar.REACH and point.y > rim.y:
				rim = Vector2(flat.length(), point.y)
		for point: Vector3 in skin:
			var flat := Vector2(point.x, point.z) - middle
			if absf(way.angle_to(flat)) < PI / 24.0 and absf(point.y - rim.y + 0.004) < 0.004:
				out = maxf(out, flat.length() - rim.x)
	return out


## The farthest from the middle, to the side, of the face's points between two heights.
func _widest(points: PackedVector3Array, low: float, high: float) -> float:
	var out: float = 0.0
	for point: Vector3 in points:
		if point.y >= low and point.y <= high and point.z > PersonFace.EAR_DEPTH:
			out = maxf(out, absf(point.x))
	return out


func test_nothing_round_the_collar_follows_the_arms() -> void:
	var record: Dictionary = _record("male")
	var mesh: ArrayMesh = PersonMesh.build(record, _models(record), PersonLook.NEAR)
	var skin: Array = mesh.surface_get_arrays(1)
	var points: PackedVector3Array = skin[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = skin[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = skin[Mesh.ARRAY_WEIGHTS]
	var pulled: float = 0.0
	for slot: int in range(0, points.size() * 4):
		if bones[slot] > PersonMesh.HEAD_BONE:
			pulled = maxf(pulled, weights[slot])
	assert_float(pulled).is_less(0.01)


func test_a_woman_and_a_man_of_one_look_differ() -> void:
	var look: Dictionary = {"jaw": "broad", "brows": "thick", "head": "square", "age": "adult"}
	var woman: Dictionary = _record("female", look)
	var man: Dictionary = _record("male", look)
	assert_array(PersonLook.pieces(woman)["hair"]).contains(["brows_fine_thick"])
	assert_array(PersonLook.pieces(man)["hair"]).contains(["brows_thick"])
	assert_float(_jaw(woman)).is_less(_jaw(man) * 0.93)


## The width of the finished jaw against the width of the head.
func _jaw(record: Dictionary) -> float:
	var models: Dictionary[String, ArrayMesh] = _models(record)
	var skin: PackedVector3Array = _points(PersonMesh.build(record, models, PersonLook.NEAR), 1)
	var eye: float = 0.0
	var eyes: PackedVector3Array = _points(models["eyes"])
	for point: Vector3 in eyes:
		eye += point.y / eyes.size()
	return _widest(skin, eye - 0.096, eye - 0.08) / _widest(skin, eye - 0.01, eye + 0.01)
