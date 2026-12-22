## Tests for the Drone's thermal camera on the set (research E16): DroneHeatLayer adds hidden warm
## bodies without moving the plain picture, and DroneThermal paints the set cold and the warm
## bodies hot, shows the hidden ones and gives the set its own look back.
## Bible: docs/content/location-record.md section 4 (Step 3, upgrades)
extends GdUnitTestSuite


func _facts(animals: WorldDef.Animals, life: WorldDef.Life) -> WorldFacts:
	var facts := WorldFacts.new()
	facts.world_id = &"thermal_test"
	facts.atmosphere = WorldDef.Atmosphere.BREATHABLE
	facts.animals = animals
	facts.life = life
	return facts


func _kinds(spec: DroneSetSpec) -> Array[StringName]:
	var kinds: Array[StringName] = []
	for prop: DronePropSpec in spec.props:
		kinds.append(prop.kind)
	return kinds


## The heat layer only adds props at the end: the plain set's props are unchanged.
func test_the_plain_picture_is_the_same() -> void:
	var facts: WorldFacts = _facts(WorldDef.Animals.PRESENT, WorldDef.Life.PEOPLE)
	var plain: DroneSetSpec = DroneSetBuilder.build(facts)
	var thermal: DroneSetSpec = DroneSetBuilder.build(facts, DroneSetBuilder.thermal_layers())
	assert_int(thermal.props.size()).is_greater(plain.props.size())
	for index: int in plain.props.size():
		assert_array(thermal.props[index].to_array()).is_equal(plain.props[index].to_array())


## Animals in cover by how many there are; a settlement where people live; nothing on a dead world.
func test_what_shows_warm() -> void:
	var none: DroneSetSpec = DroneSetBuilder.build(
		_facts(WorldDef.Animals.NONE, WorldDef.Life.NONE), DroneSetBuilder.thermal_layers()
	)
	assert_array(_kinds(none)).not_contains([DroneHeatLayer.ANIMAL, DroneHeatLayer.PERSON])
	var wild: DroneSetSpec = DroneSetBuilder.build(
		_facts(WorldDef.Animals.LARGE, WorldDef.Life.ANIMALS), DroneSetBuilder.thermal_layers()
	)
	assert_int(_kinds(wild).count(DroneHeatLayer.ANIMAL)).is_equal(3)
	assert_array(_kinds(wild)).not_contains([DroneHeatLayer.PERSON])
	var people: DroneSetSpec = DroneSetBuilder.build(
		_facts(WorldDef.Animals.NONE, WorldDef.Life.PEOPLE), DroneSetBuilder.thermal_layers()
	)
	assert_int(_kinds(people).count(DroneHeatLayer.PERSON)).is_equal(5)
	assert_int(_kinds(people).count(DroneHeatLayer.HOUSE)).is_equal(3)


## On: hidden bodies show, warm ones paint hot, the rest cold, under the thermal sky. Off: back.
func test_thermal_on_and_off() -> void:
	var facts: WorldFacts = _facts(WorldDef.Animals.PRESENT, WorldDef.Life.PEOPLE)
	var root: Node3D = auto_free(
		DroneSetRenderer.build(DroneSetBuilder.build(facts, DroneSetBuilder.thermal_layers()))
	)
	var hidden: Node3D = root.get_node(NodePath(String(DroneHeatLayer.PERSON)))
	var animal: Node3D = root.get_node(^"animal")
	var world: WorldEnvironment = root.get_child(0) as WorldEnvironment
	var day: Environment = world.environment
	var ground: MeshInstance3D = root.get_node(^"Ground") as MeshInstance3D
	var ground_own: Material = ground.material_override
	assert_bool(hidden.visible).is_false()
	DroneThermal.set_on(root, true)
	assert_bool(hidden.visible).is_true()
	var hot: GeometryInstance3D = animal.find_children("*", "GeometryInstance3D", true, false)[0]
	var ring: GeometryInstance3D = (
		root.get_node(^"Ring").find_children("*", "GeometryInstance3D", true, false)[0]
	)
	assert_bool((hot.material_override as BaseMaterial3D).emission_enabled).is_true()
	assert_bool((ring.material_override as BaseMaterial3D).emission_enabled).is_false()
	assert_object(ground.material_override).is_not_same(ground_own)
	assert_object(world.environment).is_not_same(day)
	var far: MeshInstance3D = root.get_node(^"Horizon/FarGround") as MeshInstance3D
	assert_object(far.material_override).is_same(ground.material_override)
	DroneThermal.set_on(root, false)
	assert_bool(hidden.visible).is_false()
	assert_object(hot.material_override).is_null()
	assert_object(world.environment).is_same(day)
	assert_object(ground.material_override).is_same(ground_own)


## Scenery is cool, and colder when green (plants) or pale blue (ice); bodies are hotter.
func test_heat_of_colours() -> void:
	var rock: float = DroneThermal.heat_of(Color("#6b5a48"))
	assert_float(rock).is_less(DroneThermal.heat_of_kind(&"animal"))
	assert_float(DroneThermal.heat_of(Color("#3f7a35"))).is_less(rock)
	assert_float(DroneThermal.heat_of(Color("#cfe6f2"))).is_less(rock)
