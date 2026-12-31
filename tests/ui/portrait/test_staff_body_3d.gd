## Tests for the 3D people: every record the game can roll gives a figure from pieces that
## exist, the record's shapes change the mesh, a figure faces the way it goes, and the
## setting swaps figures and sprites without losing who is where.
## Bible: docs/content/portraits.md
extends GdUnitTestSuite

const FIELDS: Array[String] = ["military", "science", "engineering", "office", "medicine"]


func after_test() -> void:
	Settings.set_value(&"display", PeopleStyle.SETTING, true)


func _record(seed_text: String, changes: Dictionary = {}) -> Dictionary:
	var record: Dictionary = AppearanceRules.roll_seeded(seed_text, "military", "male")
	record.merge(changes, true)
	return record


func _sprite(record: Dictionary, detail: String = PersonLook.HALL) -> StaffSprite3D:
	var sprite: StaffSprite3D = auto_free(StaffSprite3D.new())
	add_child(sprite)
	sprite.detail = detail
	sprite.use_body(true)
	sprite.show_person(&"someone", record)
	StaffSprite3D.build_next()
	return sprite


func test_every_look_names_pieces_and_shapes_the_models_have() -> void:
	for sex: String in AppearanceRules.SEXES:
		for detail: String in [PersonLook.NEAR, PersonLook.HALL, PersonLook.FAR]:
			var names: Array[String] = _piece_names(sex, detail)
			var shapes: Array[String] = _shape_names(sex, detail)
			for index: int in 60:
				var record: Dictionary = AppearanceRules.roll_seeded(
					"look %d" % index, FIELDS[index % FIELDS.size()], sex
				)
				for group: Array in PersonLook.pieces(record, detail).values():
					assert_array(names).contains(group)
				assert_array(shapes).contains(PersonLook.shapes(record).keys())


## The shapes of any piece of the model of [param sex] at [param detail].
func _shape_names(sex: String, detail: String) -> Array[String]:
	var path: String = PersonLook.model_path({"sex": sex}, detail)
	var model: Node = auto_free((load(path) as PackedScene).instantiate())
	var out: Array[String] = ["slim", "broad", "older"]  # the body's, not in a portrait
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh as ArrayMesh
		for index: int in mesh.get_blend_shape_count():
			out.append(String(mesh.get_blend_shape_name(index)))
	return out


func test_every_uniform_has_a_cut_and_its_paint() -> void:
	for field: String in AppearanceRules.VARIANTS:
		for variant: String in AppearanceRules.VARIANTS[field]:
			assert_bool(PersonLook.CUTS.has(variant)).is_true()
			(
				assert_bool(ResourceLoader.exists(PersonLook.paint_path({"variant": variant})))
				. is_true()
			)


func test_the_record_shapes_the_figure() -> void:
	var slim: StaffSprite3D = _sprite(_record("a", {"build": "slim"}))
	var broad: StaffSprite3D = _sprite(_record("a", {"build": "broad"}))
	assert_float(_depth(broad)).is_greater(_depth(slim))


## How far the clothes stand out before and behind the body, on average.
func _depth(sprite: StaffSprite3D) -> float:
	var cloth: Array = sprite.get_body().get_mesh().surface_get_arrays(0)
	var points: PackedVector3Array = cloth[Mesh.ARRAY_VERTEX]
	var total: float = 0.0
	for point: Vector3 in points:
		total += absf(point.z)
	return total / points.size()


func test_a_figure_is_light() -> void:
	for index: int in 30:
		var record: Dictionary = AppearanceRules.roll_seeded("hall %d" % index, FIELDS[index % 5])
		if index % 3 == 0:
			record.merge({"hair": "curly", "accessory": "glasses"}, true)  # the heaviest
		var mesh: ArrayMesh = _sprite(record).get_body().get_mesh()
		assert_int(mesh.get_surface_count()).is_less_equal(5)
		var corners: int = 0
		for surface: int in mesh.get_surface_count():
			corners += mesh.surface_get_array_index_len(surface)
		assert_int(corners / 3).override_failure_message(str(record)).is_less(10000)


func test_a_figure_of_the_base_is_one_light_surface() -> void:
	for index: int in 10:
		var record: Dictionary = AppearanceRules.roll_seeded("far %d" % index, FIELDS[index % 5])
		var sprite: StaffSprite3D = _sprite(record, PersonLook.FAR)
		var mesh: ArrayMesh = sprite.get_body().get_mesh()
		assert_int(mesh.get_surface_count()).is_equal(1)
		assert_int(mesh.surface_get_array_index_len(0) / 3).is_less(4000)


func test_every_level_of_detail_has_the_pieces_it_shows() -> void:
	for sex: String in AppearanceRules.SEXES:
		var hall: Array[String] = _piece_names(sex, PersonLook.HALL)
		assert_array(_piece_names(sex, PersonLook.FAR)).contains_exactly_in_any_order(hall)
		var near: Array[String] = _piece_names(sex, PersonLook.NEAR)
		for piece: String in hall:
			if (
				piece.get_slice("_", 0)
				in ["head", "eyes", "lashes", "hair", "brows", "beard", "wear"]
			):
				assert_array(near).contains([piece])


func _piece_names(sex: String, detail: String) -> Array[String]:
	var path: String = PersonLook.model_path({"sex": sex}, detail)
	var model: Node = auto_free((load(path) as PackedScene).instantiate())
	var out: Array[String] = []
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		out.append(String(node.name))
	return out


func test_every_pose_of_the_base_has_a_movement() -> void:
	var sprite: StaffSprite3D = _sprite(_record("e"), PersonLook.FAR)
	for pose: String in BodyFrames.poses():
		sprite.set_pose(pose, "front")
		assert_str(String(sprite.get_body().cycle())).is_equal(pose)


func test_people_are_3d_until_the_setting_is_off() -> void:
	assert_bool(PeopleStyle.is_3d()).is_true()
	var person: StaffSprite3D = auto_free(PeopleStyle.new_person(PersonLook.FAR))
	add_child(person)
	assert_object(person.get_body()).is_not_null()
	Settings.set_value(&"display", PeopleStyle.SETTING, false)
	assert_object(person.get_body()).is_null()
	Settings.set_value(&"display", PeopleStyle.SETTING, true)
	assert_object(person.get_body()).is_not_null()


func test_other_peoples_have_no_figure() -> void:
	assert_bool(PeopleStyle.has_figure(_record("f"))).is_true()
	assert_bool(PeopleStyle.has_figure(AlienLook.roll("kindred", "elder", "f"))).is_false()


func test_a_figure_made_on_another_thread_is_the_same() -> void:
	var record: Dictionary = _record("g")
	var job: PersonJob = PersonJob.start(record, PersonLook.HALL)
	while job == null:
		await get_tree().process_frame
		job = PersonJob.start(record, PersonLook.HALL)
	var made: ArrayMesh = job.mesh()
	var now: ArrayMesh = PersonJob.at_once(record, PersonLook.HALL).mesh()
	assert_int(made.get_surface_count()).is_equal(now.get_surface_count())
	assert_array(made.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]).is_equal(
		now.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
	)


func test_a_person_does_not_change_the_pieces_of_the_next() -> void:
	var first: ArrayMesh = PersonJob.at_once(_record("h"), PersonLook.HALL).mesh()
	PersonJob.at_once(_record("i", {"build": "broad", "age": "older"}), PersonLook.HALL)
	var again: ArrayMesh = PersonJob.at_once(_record("h"), PersonLook.HALL).mesh()
	assert_array(again.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]).is_equal(
		first.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	)


func test_a_figure_turns_the_way_it_walks() -> void:
	var sprite: StaffSprite3D = _sprite(_record("c"))
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	sprite.face_motion(Vector3(1, 0, 0), camera)
	assert_str(String(sprite.get_body().cycle())).is_equal("walk")
	assert_float(sprite.get_body().rotation.y).is_equal_approx(PI * 0.5, 0.01)


func test_the_sprite_comes_back() -> void:
	var sprite: StaffSprite3D = _sprite(_record("d"))
	assert_object(sprite.sprite_frames).is_null()
	sprite.use_body(false)
	StaffSprite3D.build_next()
	assert_object(sprite.get_body()).is_null()
	assert_object(sprite.sprite_frames).is_not_null()
	assert_str(String(sprite.person_id)).is_equal("someone")


func test_the_middle_of_the_face_follows_the_pose_and_not_the_place() -> void:
	var furthest: float = 0.0
	for index: int in 6:
		var body: StaffBody3D = auto_free(StaffBody3D.new())
		add_child(body)
		body.show_record(
			AppearanceRules.roll_seeded("lean %d" % index, FIELDS[index % FIELDS.size()])
		)
		body.stand_still()
		var side: float = body.face_side()
		furthest = maxf(furthest, absf(side))
		assert_float(side).is_between(-0.06, 0.06)
		body.position.x = 3.0
		assert_float(body.face_side()).is_equal_approx(side, 0.0001)
	assert_float(furthest).is_greater(0.002)
