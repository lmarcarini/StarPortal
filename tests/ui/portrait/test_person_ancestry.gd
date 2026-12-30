## Tests for the 3D faces of each people: shapes that the models have, freckles and moles.
## Bible: docs/content/portraits.md
extends GdUnitTestSuite


func _of(people: String, index: int) -> Dictionary:
	var record: Dictionary = AppearanceRules.roll_seeded("face %d" % index, "office")
	record.merge({"ancestry": people, "ancestry_two": people, "skin": 0}, true)
	return record


func _freckled(people: String) -> int:
	var out: int = 0
	for index: int in 300:
		out += 1 if PersonAncestry.freckles(_of(people, index)) > 0.0 else 0
	return out


func test_every_people_has_a_face_of_its_own() -> void:
	var peoples: Array = AncestryRules.PEOPLES.keys()
	assert_array(PersonAncestry.SHAPES.keys()).contains_exactly_in_any_order(peoples)
	var faces: Dictionary = {}
	for people: String in peoples:
		faces[str(PersonAncestry.SHAPES[people])] = true
	assert_int(faces.size()).is_equal(peoples.size())


func test_the_models_have_every_shape() -> void:
	for sex: String in ["female", "male"]:
		var scene: PackedScene = load("res://art/3d/people/person_%s_near.glb" % sex)
		var root: Node = auto_free(scene.instantiate())
		var names: Dictionary = {}
		for found: Node in root.find_children("*", "MeshInstance3D", true, false):
			var mesh: ArrayMesh = (found as MeshInstance3D).mesh
			for index: int in mesh.get_blend_shape_count():
				names[String(mesh.get_blend_shape_name(index))] = true
		for people: String in PersonAncestry.SHAPES:
			assert_array(names.keys()).contains(PersonAncestry.SHAPES[people].keys())


func test_a_person_always_has_the_same_face() -> void:
	for index: int in 20:
		var record: Dictionary = _of("lebanese", index)
		var again: Dictionary = record.duplicate(true)
		assert_dict(PersonAncestry.shapes(again)).is_equal(PersonAncestry.shapes(record))
		assert_array(PersonWear.moles(again)).is_equal(PersonWear.moles(record))


func test_freckles_are_commonest_among_the_irish_and_possible_elsewhere() -> void:
	var irish: int = _freckled("irish")
	assert_int(irish).is_greater(150)
	assert_int(_freckled("italian")).is_between(5, irish / 2)
	assert_int(_freckled("peruvian")).is_less(30)


func test_some_people_have_moles_and_most_have_none() -> void:
	var with_moles: int = 0
	for index: int in 300:
		var moles: PackedVector3Array = PersonWear.moles(_of("portuguese", index))
		assert_int(moles.size()).is_less_equal(3)
		with_moles += 0 if moles.is_empty() else 1
	assert_int(with_moles).is_between(45, 130)
