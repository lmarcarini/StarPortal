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
	(
		assert_array(spec.layer_ids)
		. contains_exactly(
			[
				&"ground",
				&"ring",
				&"sky",
				&"weather",
				&"surface",
				&"water",
				&"animals",
				&"ruins",
				&"anomaly",
				&"set_piece",
				&"ring_site",
				&"hazard",
				&"path",
				&"horizon",
				&"outland",
				&"motion",
			]
		)
	)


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
	assert_int(after.props.size()).is_equal(before.props.size() + 1)
	assert_array(after.layer_ids).contains([&"rocks"])
	assert_bool(before.camera_position == after.camera_position).is_true()
	assert_bool(before.sky_top == after.sky_top).is_true()
	var again: DroneSetSpec = DroneSetBuilder.build(_facts(), layers)
	assert_bool(after.to_array() == again.to_array()).is_true()


func test_a_scene_gives_its_worlds_set() -> void:
	var facts: WorldFacts = _facts()
	var spec: DroneSetSpec = DroneSetBuilder.for_scene(facts.scene())
	assert_bool(spec.ring_open).is_true()
	var same: DroneSetSpec = DroneSetBuilder.build(facts)
	same.ring_open = true
	assert_bool(spec.to_array() == same.to_array()).is_true()
	assert_object(DroneSetBuilder.for_scene(WorldScene.new())).is_null()


func test_the_set_builds_nodes_with_a_camera_and_a_ring() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.build(_facts())
	var root: Node3D = DroneSetRenderer.build(spec)
	assert_object(root.get_node_or_null("Camera")).is_not_null()
	assert_object(root.get_node_or_null("Ring")).is_not_null()
	assert_object(root.get_node_or_null("Ground")).is_not_null()
	root.free()


func test_the_ring_on_a_world_is_the_bases_model() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.build(_facts())
	var root: Node3D = auto_free(DroneSetRenderer.build(spec))
	var ring := root.get_node(^"Ring/Model") as MeshInstance3D
	assert_object(ring.mesh).is_same(Ring3DBuild.shared())
	assert_int(ring.mesh.get_surface_count()).is_greater(1)
	assert_float(ring.scale.x * RingMesh.R_OUT).is_equal_approx(spec.ring_radius, 0.001)


func test_each_terrain_has_its_own_shape() -> void:
	var shapes: Dictionary[int, Array] = {}
	for terrain: int in WorldDef.Terrain.values():
		var facts: WorldFacts = _facts()
		facts.terrain = terrain
		var spec: DroneSetSpec = DroneSetBuilder.build(facts)
		var heights: Array = []
		for step: int in 12:
			heights.append(snappedf(spec.ground_height(20.0 + step * 3.0, -25.0 + step), 0.01))
		shapes[terrain] = heights
		if terrain == WorldDef.Terrain.FLAT:
			assert_float(spec.relief_height).is_equal(0.0)
		assert_int(spec.terrain).is_equal(terrain)
	for first: int in shapes:
		for second: int in shapes:
			if first < second:
				assert_bool(shapes[first] == shapes[second]).is_false()


func test_mountains_are_taller_than_marsh_and_marsh_has_pools() -> void:
	var mountain: WorldFacts = _facts()
	mountain.terrain = WorldDef.Terrain.MOUNTAINOUS
	var marsh: WorldFacts = _facts()
	marsh.terrain = WorldDef.Terrain.MARSH
	var peak: float = 0.0
	var marsh_peak: float = 0.0
	var high: DroneSetSpec = DroneSetBuilder.build(mountain)
	var low: DroneSetSpec = DroneSetBuilder.build(marsh)
	for x: int in range(-50, 50, 4):
		for z: int in range(-50, 50, 4):
			peak = maxf(peak, high.ground_height(x, z))
			marsh_peak = maxf(marsh_peak, low.ground_height(x, z))
	assert_float(peak).is_greater(8.0)
	assert_float(marsh_peak).is_less(1.0)
	var pool: Color = DroneTerrainRules.vertex_color(low, 0.0)
	assert_bool(pool == low.ground_color).is_false()


func test_storms_bring_weather_by_climate() -> void:
	var snow: WorldFacts = _facts()
	snow.climate = WorldDef.Climate.FROZEN
	snow.weather = WorldDef.Weather.STORMS
	assert_int(DroneSetBuilder.build(snow).precip).is_equal(DroneSetSpec.Precip.SNOW)
	var dust: WorldFacts = _facts()
	dust.climate = WorldDef.Climate.ARID
	dust.weather = WorldDef.Weather.EXTREMES
	var dusty: DroneSetSpec = DroneSetBuilder.build(dust)
	assert_int(dusty.precip).is_equal(DroneSetSpec.Precip.DUST)
	assert_float(dusty.fog_density).is_greater_equal(0.018)
	var rain: WorldFacts = _facts()
	rain.climate = WorldDef.Climate.TROPICAL
	rain.atmosphere = WorldDef.Atmosphere.BREATHABLE
	rain.sky = WorldDef.SkyColour.BLUE
	rain.weather = WorldDef.Weather.STORMS
	var wet: DroneSetSpec = DroneSetBuilder.build(rain)
	assert_int(wet.precip).is_equal(DroneSetSpec.Precip.RAIN)
	assert_float(wet.cloud_cover).is_greater(0.85)
	var calm: DroneSetSpec = DroneSetBuilder.build(_facts())
	assert_int(calm.precip).is_equal(DroneSetSpec.Precip.NONE)


func test_heat_shows_shimmer_only_under_a_sun() -> void:
	var hot: WorldFacts = _facts()
	hot.terrain = WorldDef.Terrain.DUNES
	hot.sun = WorldDef.Sun.WHITE
	assert_float(DroneSetBuilder.build(hot).shimmer).is_greater(0.5)
	hot.sun = WorldDef.Sun.HIDDEN
	assert_float(DroneSetBuilder.build(hot).shimmer).is_equal(0.0)
	assert_float(DroneSetBuilder.build(_facts()).shimmer).is_equal(0.0)


func test_the_weather_nodes_follow_the_description() -> void:
	var facts: WorldFacts = _facts()
	facts.climate = WorldDef.Climate.FROZEN
	facts.weather = WorldDef.Weather.STORMS
	facts.terrain = WorldDef.Terrain.DUNES
	facts.sun = WorldDef.Sun.WHITE
	facts.location_type = WorldDef.LocationType.MOON
	facts.atmosphere = WorldDef.Atmosphere.THIN
	facts.sky = WorldDef.SkyColour.PALE
	var root: Node3D = DroneSetRenderer.build(DroneSetBuilder.build(facts))
	for node_name: String in ["Precipitation", "Clouds", "SkyBody"]:
		assert_object(root.get_node_or_null(node_name)).is_not_null()
	assert_object(root.get_node("Camera").get_node_or_null("Shimmer")).is_not_null()
	root.free()
	var plain: Node3D = DroneSetRenderer.build(DroneSetBuilder.build(_facts()))
	assert_object(plain.get_node_or_null("Precipitation")).is_null()
	assert_object(plain.get_node_or_null("SkyBody")).is_null()
	plain.free()


func test_the_saved_photo_path_is_per_world() -> void:
	assert_str(DronePhotoRules.path_of(&"a")).is_not_equal(DronePhotoRules.path_of(&"b"))
	assert_bool(DronePhotoRules.save(&"x", null)).is_false()


func test_the_saved_photo_cache_changes_with_the_look() -> void:
	assert_str(DronePhotoRules.path_of(&"a")).ends_with("_v15.png")


func test_the_stamp_names_the_world_and_the_time() -> void:
	var stamp: String = DronePhotoRules.stamp("STILLWATER", "07:01")
	assert_str(stamp).contains("STILLWATER").contains("07:01")
