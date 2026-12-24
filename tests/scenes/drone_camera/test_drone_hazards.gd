## Tests the signs of danger in the Drone's picture (DroneHazardLayer): each shows with its fact,
## grows with how bad it is, and is absent from a safe world; and the pictures that misled readers
## (snow without air, a mountain filling the view) stay mended.
## Bible: docs/content/location-record.md section 4 (photo cues)
extends GdUnitTestSuite


func _forest() -> WorldFacts:
	var facts := WorldFacts.new()
	facts.world_id = &"hazard_a"
	facts.biome = WorldDef.Biome.FOREST
	facts.atmosphere = WorldDef.Atmosphere.BREATHABLE
	facts.sky = WorldDef.SkyColour.BLUE
	facts.climate = WorldDef.Climate.TEMPERATE
	facts.temperature_c = 15
	facts.life = WorldDef.Life.PLANTS
	facts.plants = WorldDef.Plants.DENSE
	return facts


func _count(facts: WorldFacts, kind: StringName) -> int:
	var total: int = 0
	for prop: DronePropSpec in DroneSetBuilder.build(facts).props:
		if prop.kind == kind:
			total += 1
	return total


func test_a_safe_world_shows_no_signs() -> void:
	var facts: WorldFacts = _forest()
	for kind: StringName in [&"blight", &"spore_cloud", &"gas_plume", &"live_lamp", &"live_post"]:
		assert_int(_count(facts, kind)).is_equal(0)
	assert_float(DroneSetBuilder.build(facts).specks).is_equal(0.0)


func test_diseased_growth_spreads_with_the_biohazard() -> void:
	var facts: WorldFacts = _forest()
	facts.biohazard = WorldDef.Biohazard.LOW
	var low: int = _count(facts, &"blight")
	facts.biohazard = WorldDef.Biohazard.HIGH
	assert_int(low).is_greater(0)
	assert_int(_count(facts, &"blight")).is_greater(low)


func test_a_swamp_shows_pools_and_gas() -> void:
	var facts: WorldFacts = _forest()
	facts.terrain = WorldDef.Terrain.MARSH
	facts.water = WorldDef.Water.STANDING
	facts.swamp_gas = true
	var spec: DroneSetSpec = DroneSetBuilder.build(facts)
	assert_int(spec.ponds.size()).is_equal(4)
	assert_int(_count(facts, &"gas_plume")).is_equal(4)
	for pond: Vector4 in spec.ponds:
		assert_float(spec.ground_height(pond.x, pond.z)).is_less(pond.y)


func test_live_works_burn_only_where_there_is_power() -> void:
	var facts: WorldFacts = _forest()
	facts.structures = WorldDef.Structures.RUINS
	assert_int(_count(facts, &"live_post")).is_equal(0)
	facts.energy_potential = WorldDef.Amount.MODERATE
	assert_int(_count(facts, &"live_post")).is_equal(1)
	facts.energy_potential = WorldDef.Amount.HIGH
	assert_int(_count(facts, &"live_post")).is_equal(3)
	assert_int(_count(facts, &"live_lamp")).is_greater(1)


func test_no_plant_hides_a_lit_post() -> void:
	var facts: WorldFacts = _forest()
	facts.structures = WorldDef.Structures.RUINS
	facts.energy_potential = WorldDef.Amount.HIGH
	var spec: DroneSetSpec = DroneSetBuilder.build(facts)
	var eye := Vector2(spec.camera_position.x, spec.camera_position.z)
	for post: DronePropSpec in spec.props:
		if post.kind != &"live_post":
			continue
		var end := Vector2(post.position.x, post.position.z)
		for prop: DronePropSpec in spec.props:
			if prop.kind != &"tree":
				continue
			var flat := Vector2(prop.position.x, prop.position.z)
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(flat, eye, end)
			assert_float(flat.distance_to(near)).is_greater(prop.size.x * 0.5)


func test_radiation_speckles_the_picture() -> void:
	var facts: WorldFacts = _forest()
	facts.radiation = WorldDef.Radiation.RAISED
	var raised: float = DroneSetBuilder.build(facts).specks
	facts.radiation = WorldDef.Radiation.HIGH
	assert_float(raised).is_greater(0.0)
	assert_float(DroneSetBuilder.build(facts).specks).is_greater(raised)


func test_no_snow_falls_without_air() -> void:
	var facts := WorldFacts.new()
	facts.world_id = &"hazard_b"
	facts.climate = WorldDef.Climate.FROZEN
	facts.temperature_c = -40
	var airless: DroneSetSpec = DroneSetBuilder.build(facts)
	assert_int(airless.precip).is_equal(DroneSetSpec.Precip.NONE)
	facts.atmosphere = WorldDef.Atmosphere.THIN
	assert_int(DroneSetBuilder.build(facts).precip).is_equal(DroneSetSpec.Precip.SNOW)


func test_the_drone_does_not_look_down_a_mountainside() -> void:
	var facts: WorldFacts = _forest()
	facts.terrain = WorldDef.Terrain.MOUNTAINOUS
	for index: int in 12:
		facts.world_id = StringName("hazard_peak_%d" % index)
		var spec: DroneSetSpec = DroneSetBuilder.build(facts)
		assert_float(spec.camera_position.y - spec.ring_position.y).is_less(6.0)


func test_every_sign_builds_a_node() -> void:
	for kind: StringName in [&"blight", &"spore_cloud", &"gas_plume", &"live_lamp", &"live_post"]:
		var prop := DronePropSpec.create(kind, Vector3.ZERO, Vector3.ONE, Color.RED)
		var node: Node3D = auto_free(DroneHazardMeshes.build(prop))
		assert_int(node.get_child_count()).is_greater(0)


func test_the_ground_rots_under_every_patch() -> void:
	var facts: WorldFacts = _forest()
	var clean: ShaderMaterial = DroneGroundMesh.material_of(DroneSetBuilder.build(facts))
	var none: int = clean.get_shader_parameter(&"patch_count")
	facts.biohazard = WorldDef.Biohazard.HIGH
	var sick: ShaderMaterial = DroneGroundMesh.material_of(DroneSetBuilder.build(facts))
	var many: int = sick.get_shader_parameter(&"patch_count")
	assert_int(none).is_equal(0)
	assert_int(many).is_equal(_count(facts, &"blight"))


func test_a_patch_is_the_same_every_time() -> void:
	var prop := DronePropSpec.create(&"blight", Vector3(3, 0, 5), Vector3(3, 1.4, 3), Color.RED)
	var first: Node3D = auto_free(DroneBlightMesh.build(prop))
	var second: Node3D = auto_free(DroneBlightMesh.build(prop))
	var one: MeshInstance3D = first.get_child(0)
	var two: MeshInstance3D = second.get_child(0)
	assert_array(one.mesh.surface_get_arrays(0)).is_equal(two.mesh.surface_get_arrays(0))
