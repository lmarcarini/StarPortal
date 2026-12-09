## Tests for the Drone camera's set (M15-01): the description is pure data, the same for the same
## world, and follows the world's facts; layers compose without moving each other; the set
## renders to nodes. Pixels are not checked.
## Bible: docs/content/act1-locations.md section 6 (way 1)
extends GdUnitTestSuite

const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")


func _facts(world_id: StringName = &"set_a") -> WorldFacts:
	var facts := WorldFacts.new()
	facts.world_id = world_id
	return facts


func test_the_same_world_gives_the_same_description() -> void:
	var first: Array = DroneSetBuilder.build(_facts()).to_array()
	assert_bool(first == DroneSetBuilder.build(_facts()).to_array()).is_true()


func test_worlds_with_equal_facts_differ_by_their_id() -> void:
	var first: Array = DroneSetBuilder.build(_facts(&"set_a")).to_array()
	assert_bool(first == DroneSetBuilder.build(_facts(&"set_b")).to_array()).is_false()


func test_the_seed_is_the_hash_of_the_world_id() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.build(_facts())
	assert_int(spec.seed_value).is_equal(ConsoleLog.stable_hash("set_a"))


func test_the_description_follows_the_facts() -> void:
	var facts: WorldFacts = _facts()
	facts.terrain = WorldDef.Terrain.MOUNTAINOUS
	facts.climate = WorldDef.Climate.FROZEN
	facts.sun = WorldDef.Sun.HIDDEN
	facts.weather = WorldDef.Weather.STORMS
	facts.location_type = WorldDef.LocationType.MOON
	var spec: DroneSetSpec = DroneSetBuilder.build(facts)
	assert_float(spec.relief_height).is_greater(10.0)
	assert_float(spec.sun_energy).is_equal(0.0)
	assert_float(spec.sky_body_size).is_greater(0.0)
	assert_float(spec.ground_color.get_luminance()).is_greater(0.5)
	assert_bool(spec.cues.has(PhotoCues.Cue.STORM)).is_true()
	assert_bool(spec.cues.has(PhotoCues.Cue.GIANT_PLANET)).is_true()
	var flat: DroneSetSpec = DroneSetBuilder.build(_facts())
	assert_float(flat.relief_height).is_equal(0.0)
	assert_float(flat.sky_body_size).is_equal(0.0)


func test_the_ring_stands_on_level_ground_and_the_eye_is_above_ground() -> void:
	var facts: WorldFacts = _facts()
	facts.terrain = WorldDef.Terrain.BROKEN
	var spec: DroneSetSpec = DroneSetBuilder.build(facts)
	assert_float(spec.ground_height(0.5, 0.5)).is_equal_approx(spec.ground_height(0, 0), 0.05)
	var eye: Vector3 = spec.camera_position
	assert_float(eye.y).is_greater(spec.ground_height(eye.x, eye.z))


func test_the_layers_listed_run_in_order() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.build(_facts())
	assert_array(spec.layer_ids).is_equal([&"ground", &"ring", &"sky"])


class _RocksLayer:
	extends DroneSetLayer

	func layer_id() -> StringName:
		return &"rocks"

	func apply(_facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
		spec.props.append(
			DronePropSpec.create(&"rock", Vector3(rng.randf(), 0, 0), Vector3.ONE, Color.GRAY)
		)


func test_a_new_layer_adds_to_the_set_without_moving_the_others() -> void:
	var layers: Array[DroneSetLayer] = DroneSetBuilder.default_layers()
	var before: DroneSetSpec = DroneSetBuilder.build(_facts(), layers)
	layers.append(_RocksLayer.new())
	var after: DroneSetSpec = DroneSetBuilder.build(_facts(), layers)
	assert_int(after.props.size()).is_equal(1)
	assert_array(after.layer_ids).contains([&"rocks"])
	assert_bool(before.camera_position == after.camera_position).is_true()
	assert_bool(before.sky_top == after.sky_top).is_true()
	var again: DroneSetSpec = DroneSetBuilder.build(_facts(), layers)
	assert_bool(after.to_array() == again.to_array()).is_true()


func test_a_scene_gives_its_worlds_set() -> void:
	var facts: WorldFacts = _facts()
	var spec: DroneSetSpec = DroneSetBuilder.for_scene(facts.scene())
	assert_bool(spec.to_array() == DroneSetBuilder.build(facts).to_array()).is_true()
	assert_object(DroneSetBuilder.for_scene(WorldScene.new())).is_null()


func test_the_set_builds_nodes_with_a_camera_and_a_ring() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.build(_facts())
	var root: Node3D = DroneSetRenderer.build(spec)
	assert_object(root.get_node_or_null("Camera")).is_not_null()
	assert_object(root.get_node_or_null("Ring")).is_not_null()
	assert_object(root.get_node_or_null("Ground")).is_not_null()
	root.free()


func test_the_saved_photo_path_is_per_world() -> void:
	assert_str(DronePhotoRules.path_of(&"a")).is_not_equal(DronePhotoRules.path_of(&"b"))
	assert_bool(DronePhotoRules.save(&"x", null)).is_false()


func test_the_stamp_names_the_world_and_the_time() -> void:
	var stamp: String = DronePhotoRules.stamp("STILLWATER", "07:01")
	assert_str(stamp).contains("STILLWATER").contains("07:01")
