## The land around a Drone set (owner, 2026-12-21): the set's own kinds of props carried on all
## round it and far out, only the kinds its cues show, clear of the cameras and of water, and
## drawn in shared pieces.
## Bible: docs/content/act1-locations.md section 6 (way 1, props)
extends GdUnitTestSuite


func _facts(plants: WorldDef.Plants) -> WorldFacts:
	var facts := WorldFacts.new()
	facts.world_id = &"outland_a"
	facts.terrain = WorldDef.Terrain.BROKEN
	facts.atmosphere = WorldDef.Atmosphere.BREATHABLE
	facts.climate = WorldDef.Climate.TEMPERATE
	facts.plants = plants
	facts.structures = WorldDef.Structures.NONE
	return facts


func _count(spec: DroneSetSpec, kinds: Array[StringName]) -> int:
	var total: int = 0
	for prop: DronePropSpec in spec.outland:
		if kinds.has(prop.kind):
			total += 1
	return total


func test_a_forest_goes_on_all_round_and_far_out() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.build(_facts(WorldDef.Plants.DENSE))
	assert_int(_count(spec, [&"tree"])).is_greater(600)
	var sectors: Dictionary[int, int] = {}
	var farthest: float = 0.0
	for prop: DronePropSpec in spec.outland:
		var away: float = Vector2(prop.position.x, prop.position.z).length()
		assert_float(away).is_greater_equal(DroneOutlandLayer.NEAR - 0.01)
		farthest = maxf(farthest, away)
		var sector: int = DroneOutlandMesh.piece_of(prop.position) % DroneOutlandMesh.SECTORS
		sectors[sector] = sectors.get(sector, 0) + 1
	assert_float(farthest).is_greater(350.0)
	assert_int(sectors.size()).is_equal(DroneOutlandMesh.SECTORS)


## The land around tells the player nothing the set does not: no plants on bare ground, no
## ruins without the ruins cue.
func test_only_what_the_set_shows() -> void:
	var bare: DroneSetSpec = DroneSetBuilder.build(_facts(WorldDef.Plants.NONE))
	assert_int(_count(bare, [&"tree", &"fungus", &"shrub", &"tuft"])).is_equal(0)
	assert_int(_count(bare, [&"rock"])).is_greater(200)
	assert_int(_count(bare, [&"ruin_wall", &"stone_block"])).is_equal(0)
	var facts: WorldFacts = _facts(WorldDef.Plants.NONE)
	facts.structures = WorldDef.Structures.SETTLEMENT
	var settled: DroneSetSpec = DroneSetBuilder.build(facts)
	assert_int(_count(settled, [&"ruin_wall", &"stone_block"])).is_equal(0)
	facts.structures = WorldDef.Structures.RUINS
	assert_int(_count(DroneSetBuilder.build(facts), [&"ruin_wall"])).is_greater(5)


func test_nothing_stands_in_a_lake() -> void:
	var facts: WorldFacts = _facts(WorldDef.Plants.DENSE)
	facts.water = WorldDef.Water.LAKE
	var spec: DroneSetSpec = DroneSetBuilder.build(facts)
	for water: DronePropSpec in spec.props:
		if water.kind != &"lake":
			continue
		for prop: DronePropSpec in spec.outland:
			var gap: Vector3 = prop.position - water.position
			assert_float(Vector2(gap.x, gap.z).length()).is_greater(water.size.x * 0.5)


func test_the_same_world_has_the_same_land() -> void:
	var facts: WorldFacts = _facts(WorldDef.Plants.SPARSE)
	var first: Array = DroneSetBuilder.build(facts).to_array()
	var second: Array = DroneSetBuilder.build(facts).to_array()
	assert_bool(first == second).is_true()


func test_every_prop_is_drawn_in_few_pieces() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.build(_facts(WorldDef.Plants.DENSE))
	var root: Node3D = auto_free(DroneOutlandMesh.build(spec))
	var drawn: int = 0
	for node: Node in root.get_children():
		drawn += (node as MultiMeshInstance3D).multimesh.instance_count
	assert_int(drawn).is_equal(spec.outland.size())
	assert_int(root.get_child_count()).is_less(600)
