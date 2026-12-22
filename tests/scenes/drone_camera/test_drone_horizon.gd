## The far distance of a Drone set (owner, 2026-12-17): ridge lines that follow the terrain, the
## ground carried on to them without a seam, haze by the air, and the far landmark a world shows,
## standing beside the Ring in the photo.
## Bible: docs/content/act1-locations.md section 6 (way 1, the horizon)
extends GdUnitTestSuite


func _facts(terrain: WorldDef.Terrain, world_id: StringName = &"far_a") -> WorldFacts:
	var facts := WorldFacts.new()
	facts.world_id = world_id
	facts.terrain = terrain
	return facts


func _tallest(band: DroneHorizonSpec.Band) -> float:
	var tallest: float = 0.0
	for height: float in band.heights:
		tallest = maxf(tallest, height)
	return tallest


func test_every_set_has_a_horizon_reaching_its_first_ridge() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.build(_facts(WorldDef.Terrain.BROKEN))
	assert_object(spec.horizon).is_not_null()
	assert_int(spec.horizon.bands.size()).is_equal(3)
	assert_float(spec.horizon.skirt_radius).is_equal(spec.horizon.bands[0].radius)
	var last: float = 0.0
	for band: DroneHorizonSpec.Band in spec.horizon.bands:
		assert_float(band.radius).is_greater(last)
		assert_int(band.heights.size()).is_equal(DroneHorizonRules.SAMPLES)
		last = band.radius


func test_mountains_stand_far_taller_than_dunes() -> void:
	var mountains: DroneSetSpec = DroneSetBuilder.build(_facts(WorldDef.Terrain.MOUNTAINOUS))
	var dunes: DroneSetSpec = DroneSetBuilder.build(_facts(WorldDef.Terrain.DUNES))
	var far_peak: float = _tallest(mountains.horizon.bands[2])
	assert_float(far_peak).is_greater(_tallest(dunes.horizon.bands[2]) * 4.0)
	assert_float(far_peak).is_greater(300.0)


func test_a_flat_world_stays_low_near_by() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.build(_facts(WorldDef.Terrain.FLAT))
	assert_float(_tallest(spec.horizon.bands[0])).is_less_equal(2.0)


func test_profiles_close_around_the_set() -> void:
	var tops: PackedFloat32Array = DroneHorizonRules.profile(
		DroneHorizonRules.Shape.RIDGED, 20.0, 100.0, 42
	)
	var step: float = absf(tops[0] - tops[tops.size() - 1])
	assert_float(step).is_less(25.0)
	for height: float in tops:
		assert_float(height).is_between(0.0, 100.0)


func test_an_airless_world_has_no_haze_and_things_never_clear_up_with_distance() -> void:
	assert_float(DroneAirRules.fade_at(0.0, 2000.0)).is_equal(0.0)
	for density: float in [0.004, 0.01, 0.025, 0.05]:
		var last: float = 0.0
		for step: int in 40:
			var fade: float = DroneAirRules.fade_at(density, step * 50.0)
			assert_float(fade).is_greater_equal(last)
			last = fade
		assert_float(last).is_between(0.5, 0.98)
	assert_float(DroneAirRules.fade_at(0.025, 60.0)).is_greater(
		DroneAirRules.fade_at(0.004, 60.0) + 0.2
	)


func test_the_far_ground_meets_the_ground_at_the_sets_edge() -> void:
	var facts: WorldFacts = _facts(WorldDef.Terrain.MOUNTAINOUS)
	var spec: DroneSetSpec = DroneSetBuilder.build(facts)
	for point: Vector2 in DroneHorizonMesh.edge_points(spec):
		var ground: float = spec.ground_height(point.x, point.y)
		var far: float = DroneFarGround.height(spec, point.x, point.y)
		assert_float(far).is_equal_approx(ground, 0.05)


## The far ground is one surface from the set's edge over the last ridge, and its faces look up:
## seen from above, not from below (faces turned down once left a gap before the ridges).
func test_the_far_ground_is_whole_and_faces_up() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.build(_facts(WorldDef.Terrain.FLAT))
	var root: Node3D = auto_free(DroneHorizonMesh.build(spec))
	var arrays: Array = (root.get_node("FarGround") as MeshInstance3D).mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var wrong: int = 0
	for index: int in range(0, indices.size(), 3):
		var a: Vector3 = vertices[indices[index]]
		var b: Vector3 = vertices[indices[index + 1]]
		var c: Vector3 = vertices[indices[index + 2]]
		if (c - a).cross(b - a).y <= 0.0 or normals[indices[index]].y <= 0.0:
			wrong += 1
	assert_int(wrong).is_equal(0)
	var last: Vector3 = vertices[vertices.size() - 1]
	assert_float(Vector2(last.x, last.z).length()).is_equal_approx(spec.horizon.far_radius, 1.0)
	assert_float(spec.horizon.far_radius).is_greater(
		spec.horizon.bands[spec.horizon.bands.size() - 1].radius
	)


func test_ridges_rise_out_of_the_far_ground() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.build(_facts(WorldDef.Terrain.MOUNTAINOUS))
	var ridge: DroneHorizonSpec.Band = spec.horizon.bands[1]
	var tallest: float = 0.0
	for index: int in 64:
		var angle: float = TAU * index / 64.0
		tallest = maxf(tallest, DroneFarGround.rise(spec.horizon, ridge.radius, angle))
	assert_float(tallest).is_greater(80.0)
	assert_float(DroneFarGround.rise(spec.horizon, 100.0, 1.0)).is_equal_approx(0.0, 0.01)


func test_landmarks_follow_the_facts() -> void:
	var facts := _facts(WorldDef.Terrain.FLAT)
	assert_str(DroneHorizonRules.landmark_of(facts)).is_empty()
	facts.plants = WorldDef.Plants.DENSE
	facts.biome = WorldDef.Biome.FOREST
	assert_str(DroneHorizonRules.landmark_of(facts)).is_equal(DroneHorizonRules.GIANT_TREE)
	facts.structures = WorldDef.Structures.RUINS
	assert_str(DroneHorizonRules.landmark_of(facts)).is_equal(DroneHorizonRules.TOWER)
	facts.anomaly = WorldDef.Anomaly.STRONG
	assert_str(DroneHorizonRules.landmark_of(facts)).is_equal(DroneHorizonRules.FAR_RING)
	var hot := _facts(WorldDef.Terrain.MOUNTAINOUS)
	hot.temperature_hottest_c = 70
	assert_str(DroneHorizonRules.landmark_of(hot)).is_equal(DroneHorizonRules.VOLCANO)


func test_the_landmark_stands_beside_the_ring_in_the_photo() -> void:
	var facts := _facts(WorldDef.Terrain.DUNES)
	facts.anomaly = WorldDef.Anomaly.STRONG
	var spec: DroneSetSpec = DroneSetBuilder.build(facts)
	var mark: DroneHorizonSpec.Landmark = spec.horizon.landmark
	assert_object(mark).is_not_null()
	var look: Vector3 = spec.camera_target - spec.camera_position
	var turn: float = absf(angle_difference(atan2(look.z, look.x), mark.yaw))
	var range: Vector2 = DroneHorizonLayer.LANDMARK_TURN
	assert_float(turn).is_between(range.x - 0.001, range.y + 0.001)
	assert_float(mark.haze).is_less_equal(DroneHorizonLayer.LANDMARK_HAZE)


func test_the_horizon_is_part_of_the_description() -> void:
	var facts := _facts(WorldDef.Terrain.ICE)
	var first: Array = DroneSetBuilder.build(facts).to_array()
	assert_bool(first == DroneSetBuilder.build(facts).to_array()).is_true()
	var other: Array = DroneSetBuilder.build(_facts(WorldDef.Terrain.ICE, &"far_b")).to_array()
	assert_bool(first[first.size() - 1] != other[other.size() - 1]).is_true()


func test_the_renderer_builds_the_horizon_nodes() -> void:
	var facts := _facts(WorldDef.Terrain.BROKEN)
	facts.structures = WorldDef.Structures.RUINS
	var root: Node3D = auto_free(DroneSetRenderer.build(DroneSetBuilder.build(facts)))
	var horizon: Node3D = root.get_node("Horizon") as Node3D
	assert_object(horizon.get_node("FarGround")).is_not_null()
	assert_object(horizon.get_node("Landmark")).is_not_null()
	assert_float((root.get_node("Camera") as Camera3D).far).is_greater(2000.0)
