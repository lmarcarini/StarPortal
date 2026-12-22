## The water, paths, moving things and sky of a Drone set's distance (owner, 2026-12-21): seas,
## lakes and rivers lie in the land and reach far, a path follows only what the photo already
## shows, and what moves suits the world.
## Bible: docs/content/act1-locations.md section 6 (way 1)
extends GdUnitTestSuite

const WATERS: Array[WorldDef.Water] = [
	WorldDef.Water.SEA, WorldDef.Water.LAKE, WorldDef.Water.RIVERS
]
const KINDS_IN_WATER: Array[StringName] = [&"tree", &"shrub", &"tuft", &"rock"]


func _facts(world_id: StringName = &"far_land") -> WorldFacts:
	var facts := WorldFacts.new()
	facts.world_id = world_id
	facts.atmosphere = WorldDef.Atmosphere.BREATHABLE
	facts.sky = WorldDef.SkyColour.BLUE
	facts.sun = WorldDef.Sun.YELLOW
	facts.climate = WorldDef.Climate.TEMPERATE
	facts.terrain = WorldDef.Terrain.FLAT
	facts.plants = WorldDef.Plants.SPARSE
	facts.animals = WorldDef.Animals.NONE
	facts.water = WorldDef.Water.NONE
	facts.structures = WorldDef.Structures.NONE
	return facts


func _with_water(water: WorldDef.Water, terrain: WorldDef.Terrain) -> DroneSetSpec:
	var facts: WorldFacts = _facts()
	facts.water = water
	facts.terrain = terrain
	facts.plants = WorldDef.Plants.DENSE
	return DroneSetBuilder.build(facts)


func _kinds(spec: DroneSetSpec) -> Array[StringName]:
	var kinds: Array[StringName] = []
	for mover: DroneMoverSpec in spec.movers:
		kinds.append(mover.kind)
	return kinds


func test_a_sea_reaches_the_horizon_and_the_ground_lies_under_it() -> void:
	for terrain: WorldDef.Terrain in [WorldDef.Terrain.FLAT, WorldDef.Terrain.MOUNTAINOUS]:
		var spec: DroneSetSpec = _with_water(WorldDef.Water.SEA, terrain)
		assert_object(spec.water).is_not_null()
		var out := Vector2.from_angle(spec.water.toward)
		for away: float in [40.0, 55.0, 90.0, 400.0, 1500.0]:
			var at: Vector2 = out * away
			assert_float(spec.water.edge(at)).is_greater(0.0)
			assert_float(DroneFarGround.height(spec, at.x, at.y)).is_less(spec.water.level)


func test_the_ring_stays_on_dry_ground_beside_any_water() -> void:
	for water: WorldDef.Water in WATERS:
		for index: int in 12:
			var facts: WorldFacts = _facts(StringName("shore_%d" % index))
			facts.water = water
			var spec: DroneSetSpec = DroneSetBuilder.build(facts)
			assert_float(spec.water.edge(Vector2.ZERO)).is_less(-3.0)
			var eye := Vector2(spec.camera_position.x, spec.camera_position.z)
			assert_float(spec.water.edge(eye)).is_less(0.0)


func test_a_lake_has_a_far_bank_and_a_river_runs_far_both_ways() -> void:
	var lake: DroneWaterBody = _with_water(WorldDef.Water.LAKE, WorldDef.Terrain.FLAT).water
	var out := Vector2.from_angle(lake.toward)
	assert_float(lake.edge(out * (lake.shore + 100.0))).is_greater(20.0)
	assert_float(lake.edge(out * (lake.shore + 300.0))).is_less(0.0)
	var river: DroneWaterBody = _with_water(WorldDef.Water.RIVERS, WorldDef.Terrain.FLAT).water
	for along: float in [-500.0, -100.0, 0.0, 100.0, 500.0]:
		assert_float(river.edge(river.course.point(along))).is_greater(1.0)


func test_nothing_grows_in_the_water() -> void:
	for water: WorldDef.Water in WATERS:
		var spec: DroneSetSpec = _with_water(water, WorldDef.Terrain.BROKEN)
		for prop: DronePropSpec in spec.props + spec.outland:
			if KINDS_IN_WATER.has(prop.kind):
				var at := Vector2(prop.position.x, prop.position.z)
				assert_float(spec.water.edge(at)).is_less(0.0)
		assert_bool(DroneCueRules.is_drawn(spec, PhotoCues.Cue.DENSE_PLANTS)).is_true()


## A settlement shows only to the thermal camera, so the plain picture must not have a path.
func test_a_path_only_follows_what_the_photo_shows() -> void:
	var facts: WorldFacts = _facts()
	var spec: DroneSetSpec = DroneSetBuilder.build(facts)
	assert_str(DronePathLayer.look_of(facts, spec)).is_empty()
	assert_object(spec.path).is_null()
	facts.structures = WorldDef.Structures.SETTLEMENT
	facts.life = WorldDef.Life.PEOPLE
	assert_object(DroneSetBuilder.build(facts).path).is_null()
	facts.is_guarded = true
	spec = DroneSetBuilder.build(facts)
	assert_str(spec.path_look).is_equal(DronePathLayer.TRACK)
	facts.structures = WorldDef.Structures.RUINS
	spec = DroneSetBuilder.build(facts)
	assert_str(DronePathLayer.look_of(facts, spec)).is_equal(DronePathLayer.ROAD)


func test_some_ruined_worlds_have_a_road_and_some_have_none() -> void:
	var roads: int = 0
	for index: int in 40:
		var facts: WorldFacts = _facts(StringName("ruin_%d" % index))
		facts.structures = WorldDef.Structures.RUINS
		if DroneSetBuilder.build(facts).path != null:
			roads += 1
	assert_int(roads).is_between(18, 38)


func test_a_path_never_enters_the_water() -> void:
	for index: int in 20:
		var facts: WorldFacts = _facts(StringName("wet_%d" % index))
		facts.is_guarded = true
		facts.water = WATERS[index % WATERS.size()]
		var spec: DroneSetSpec = DroneSetBuilder.build(facts)
		if spec.path == null:
			continue
		for along: int in range(3, 230, 5):
			assert_float(spec.water.edge(spec.path.point(along))).is_less(0.0)


func test_a_course_holds_its_own_middle() -> void:
	var course := DroneCourse.new()
	course.origin = Vector2(4.0, -3.0)
	course.heading = 0.9
	for along: float in [0.0, 20.0, 77.0, 300.0]:
		assert_float(course.edge(course.point(along))).is_equal_approx(course.half_width, 0.01)
	assert_float(course.edge(course.point(50.0) + Vector2(30.0, 0.0))).is_less(0.0)


func test_what_moves_suits_the_world() -> void:
	var facts: WorldFacts = _facts()
	assert_array(DroneSetBuilder.build(facts).movers).is_empty()
	facts.animals = WorldDef.Animals.SIGNS
	assert_array(_kinds(DroneSetBuilder.build(facts))).not_contains([DroneMotionLayer.BIRDS])
	facts.animals = WorldDef.Animals.PRESENT
	assert_array(_kinds(DroneSetBuilder.build(facts))).contains([DroneMotionLayer.BIRDS])
	facts.terrain = WorldDef.Terrain.DUNES
	assert_array(_kinds(DroneSetBuilder.build(facts))).contains([DroneMotionLayer.DUST])
	facts.terrain = WorldDef.Terrain.MARSH
	assert_array(_kinds(DroneSetBuilder.build(facts))).contains([DroneMotionLayer.MIST])
	facts.atmosphere = WorldDef.Atmosphere.NONE
	var airless: DroneSetSpec = DroneSetBuilder.build(facts)
	assert_array(airless.movers).is_empty()
	assert_vector(airless.wind).is_equal(Vector2.ZERO)
	assert_float(airless.cloud_shadow).is_equal(0.0)


func test_heat_hides_the_drift_and_shows_the_birds() -> void:
	var facts: WorldFacts = _facts()
	facts.terrain = WorldDef.Terrain.MARSH
	facts.animals = WorldDef.Animals.PRESENT
	var root: Node3D = auto_free(DroneSetRenderer.build(DroneSetBuilder.build(facts)))
	DroneThermal.set_on(root, true)
	for node: Node in root.get_node("Motion").get_children():
		assert_bool((node as Node3D).visible).is_equal(node is MultiMeshInstance3D)
	DroneThermal.set_on(root, false)
	for node: Node in root.get_node("Motion").get_children():
		assert_bool((node as Node3D).visible).is_true()


func test_the_sky_meets_the_land_in_one_colour() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.build(_facts())
	var environment: Environment = DroneSetRenderer.environment_of(spec)
	var sky := environment.sky.sky_material as ShaderMaterial
	assert_that(sky.get_shader_parameter(&"horizon_colour")).is_equal(spec.fog_color)
	assert_float(sky.get_shader_parameter(&"stars")).is_equal(0.0)
	var airless: WorldFacts = _facts()
	airless.atmosphere = WorldDef.Atmosphere.NONE
	environment = DroneSetRenderer.environment_of(DroneSetBuilder.build(airless))
	sky = environment.sky.sky_material as ShaderMaterial
	assert_float(sky.get_shader_parameter(&"stars")).is_equal(1.0)
