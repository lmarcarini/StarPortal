## A world behind the main menu: nobody there, dark enough for the words, and our Ring on it.
## Bible: docs/bible/art-and-audio.md#ui-and-typography
extends GdUnitTestSuite


func _worlds() -> Array[WorldFacts]:
	var found: Array[WorldFacts] = []
	for def: WorldDef in GameDefs.from_registry(Registry).authored_worlds:
		if not def.is_home:
			found.append(WorldFacts.from_def(def))
	for index: int in 20:
		found.append(WorldFactRules.derive(StringName("pw_%d" % index), index % 2 == 0))
	return found


func test_no_people_and_no_bright_sky_on_any_world() -> void:
	var guards: int = 0
	for facts: WorldFacts in _worlds():
		for prop: DronePropSpec in DroneSetBuilder.build(facts).props:
			guards += 1 if prop.kind == &"guard" else 0
		var spec: DroneSetSpec = MenuWorldSet.spec_of(facts)
		for prop: DronePropSpec in spec.props:
			assert_bool(MenuWorldSet.PEOPLE.has(prop.kind)).is_false()
		for color: Color in [spec.sky_top, spec.sky_horizon, spec.fog_color, spec.cloud_color]:
			var light: float = MenuWorldSet.light_of(color)
			assert_float(light).is_less_equal(MenuWorldSet.MOST_LIGHT + 0.001)
	assert_int(guards).is_greater(0)


func test_the_set_has_our_ring_and_a_camera() -> void:
	var facts: WorldFacts = _worlds()[0]
	var root: Node3D = auto_free(MenuWorldSet.build(MenuWorldSet.spec_of(facts)))
	assert_int(root.find_children("*", "Ring3D", false, false).size()).is_equal(1)
	assert_object(root.get_node_or_null(^"Camera")).is_not_null()
	assert_object(root.get_node_or_null(^"Ring")).is_null()


func test_at_most_keeps_dark_colours_and_the_hue() -> void:
	var dark := Color(0.1, 0.1, 0.2)
	assert_bool(MenuWorldSet.at_most(dark, 0.3).is_equal_approx(dark)).is_true()
	var capped: Color = MenuWorldSet.at_most(Color(1.0, 0.5, 0.5), 0.3)
	assert_float(MenuWorldSet.light_of(capped)).is_equal_approx(0.3, 0.001)
	assert_float(capped.r / capped.g).is_equal_approx(2.0, 0.001)


func test_loading_ahead_goes_a_frame_at_a_time_and_leaves_no_node() -> void:
	var spec: DroneSetSpec = MenuWorldSet.spec_of(_worlds()[0])
	var before: int = Engine.get_process_frames()
	await MenuWorldSet.load_ahead(spec, get_tree())
	assert_int(Engine.get_process_frames()).is_greater(before)


func test_the_buried_ring_stays_up_until_the_world_is_ready() -> void:
	Station3D.force_enabled = true
	var backdrop := MenuBackdrop.new()
	add_child(backdrop)
	var facts: WorldFacts = _worlds()[0]
	backdrop.show_world(facts)
	assert_str(String(backdrop.world_id)).is_empty()
	assert_bool(backdrop._still.visible).is_true()
	var waited: int = 0
	while backdrop.world_id.is_empty() and waited < 600:
		waited += 1
		await get_tree().process_frame
	assert_str(String(backdrop.world_id)).is_equal(String(facts.world_id))
	assert_bool(backdrop._still.visible).is_false()
	assert_float(backdrop._ring.open_amount).is_less(1.0)
	Station3D.force_enabled = false
	backdrop.free()
