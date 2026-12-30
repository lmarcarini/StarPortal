## Tests for the 3D people's glasses, eyepatches and scars: every kind is given to someone, a person
## always has the same, and a beard does not cover a scar.
## Bible: docs/content/portraits.md
extends GdUnitTestSuite


func _people(count: int, changes: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for index: int in count:
		var record: Dictionary = AppearanceRules.roll_seeded("wear %d" % index, "office")
		record.merge(changes, true)
		out.append(record)
	return out


func _seen(people: Array[Dictionary], what: Callable) -> Array:
	var out: Dictionary = {}
	for record: Dictionary in people:
		out[what.call(record)] = true
	return out.keys()


func test_every_frame_patch_and_scar_is_given_to_someone() -> void:
	var frames: Array = PersonWear.GLASSES.keys().map(
		func(frame: String) -> String: return "wear_glasses_" + frame
	)
	var glasses: Array = _seen(_people(200, {"accessory": "glasses"}), PersonWear.piece)
	assert_array(glasses).contains_exactly_in_any_order(frames)
	var covers: Array = PersonWear.PATCHES.keys().map(
		func(cover: String) -> String: return "wear_patch_" + cover
	)
	var patches: Array = _seen(_people(60, {"accessory": "patch"}), PersonWear.piece)
	assert_array(patches).contains_exactly_in_any_order(covers)
	var scarred: Dictionary = {"accessory": "scar", "facial_hair": "none"}
	var scars: Array = _seen(_people(120, scarred), PersonWear.scar)
	assert_array(scars).contains_exactly_in_any_order(PersonWear.SCARS.keys())


func test_glasses_come_in_several_colours_and_patches_on_both_sides() -> void:
	var glasses: Array = _seen(_people(120, {"accessory": "glasses"}), PersonWear.colour)
	assert_int(glasses.size()).is_greater(5)
	var sides: Array = _seen(_people(30, {"accessory": "patch"}), PersonWear.is_on_right)
	assert_array(sides).contains_exactly_in_any_order([true, false])


func test_a_person_always_wears_the_same() -> void:
	for record: Dictionary in _people(20, {"accessory": "glasses"}):
		var again: Dictionary = record.duplicate(true)
		assert_str(PersonWear.piece(again)).is_equal(PersonWear.piece(record))
		assert_bool(PersonWear.colour(again) == PersonWear.colour(record)).is_true()


func test_a_beard_does_not_cover_a_scar() -> void:
	for record: Dictionary in _people(40, {"accessory": "scar", "facial_hair": "beard"}):
		assert_array(PersonWear.HIGH_SCARS).contains([PersonWear.scar(record)])


func test_only_the_scarred_have_a_scar_on_their_skin() -> void:
	var made := ShaderMaterial.new()
	made.shader = PersonMesh.SKIN
	for record: Dictionary in _people(4, {"accessory": "none"}):
		PersonWear.mark(made, record)
	assert_object(made.get_shader_parameter(&"scar_layer")).is_null()
	for record: Dictionary in _people(1, {"accessory": "scar"}):
		PersonWear.mark(made, record)
	var layer: Vector3 = made.get_shader_parameter(&"scar_layer")
	assert_float(layer.length()).is_equal(1.0)
