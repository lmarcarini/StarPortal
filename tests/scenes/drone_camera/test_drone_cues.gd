## Tests for the Drone set's photo cues (M15-03): every cue of PhotoCues is drawn when its fact is
## set, a cue whose fact is not set is not drawn, the Ring's sites and the guards change the set,
## and the props build into nodes. Pixels are not checked.
## Bible: docs/content/location-record.md section 4 (photo cues)
extends GdUnitTestSuite


func _facts(world_id: StringName = &"cue_a") -> WorldFacts:
	var facts := WorldFacts.new()
	facts.world_id = world_id
	return facts


## Facts that set [param cue] (and nothing the cue needs besides).
func _with(cue: PhotoCues.Cue) -> WorldFacts:
	var facts: WorldFacts = _facts()
	match cue:
		PhotoCues.Cue.SNOW_ICE:
			facts.climate = WorldDef.Climate.FROZEN
		PhotoCues.Cue.HEAT:
			facts.terrain = WorldDef.Terrain.DUNES
		PhotoCues.Cue.CRACKED_EARTH:
			facts.climate = WorldDef.Climate.ARID
		PhotoCues.Cue.ROUGH_GROUND:
			facts.terrain = WorldDef.Terrain.BROKEN
		PhotoCues.Cue.STORM:
			facts.weather = WorldDef.Weather.STORMS
		PhotoCues.Cue.HAZE:
			facts.swamp_gas = true
		PhotoCues.Cue.DENSE_PLANTS:
			facts.plants = WorldDef.Plants.DENSE
		PhotoCues.Cue.ANIMALS:
			facts.animals = WorldDef.Animals.SIGNS
		PhotoCues.Cue.WATER:
			facts.water = WorldDef.Water.STANDING
		PhotoCues.Cue.RUINS:
			facts.structures = WorldDef.Structures.RUINS
		PhotoCues.Cue.ODD_LIGHTS:
			facts.anomaly = WorldDef.Anomaly.FAINT
		PhotoCues.Cue.RING_SITE:
			facts.ring_site = WorldDef.RingSite.LEDGE
		PhotoCues.Cue.GUARDS:
			facts.is_guarded = true
		PhotoCues.Cue.GIANT_PLANET:
			facts.location_type = WorldDef.LocationType.MOON
	return facts


func _kinds(spec: DroneSetSpec) -> Array[StringName]:
	var kinds: Array[StringName] = []
	for prop: DronePropSpec in spec.props:
		if not kinds.has(prop.kind):
			kinds.append(prop.kind)
	return kinds


func test_every_cue_shows_when_its_fact_is_set() -> void:
	for cue: PhotoCues.Cue in PhotoCues.Cue.values():
		var spec: DroneSetSpec = DroneSetBuilder.build(_with(cue))
		assert_bool(spec.cues.has(cue)).override_failure_message("cue %d not set" % cue).is_true()
		(
			assert_bool(DroneCueRules.is_drawn(spec, cue))
			. override_failure_message("cue %d not drawn" % cue)
			. is_true()
		)


func test_a_plain_world_draws_only_the_cues_it_has() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.build(_facts())
	assert_array(spec.cues).contains_exactly([PhotoCues.Cue.FLAT_GROUND, PhotoCues.Cue.BARE_GROUND])
	for cue: PhotoCues.Cue in PhotoCues.Cue.values():
		assert_bool(DroneCueRules.is_drawn(spec, cue)).is_equal(spec.cues.has(cue))


func test_a_world_with_every_fact_draws_every_cue() -> void:
	var facts: WorldFacts = _facts()
	facts.climate = WorldDef.Climate.FROZEN
	facts.terrain = WorldDef.Terrain.BROKEN
	facts.weather = WorldDef.Weather.STORMS
	facts.swamp_gas = true
	facts.plants = WorldDef.Plants.DENSE
	facts.animals = WorldDef.Animals.LARGE
	facts.water = WorldDef.Water.LAKE
	facts.structures = WorldDef.Structures.RUINS
	facts.anomaly = WorldDef.Anomaly.STRONG
	facts.ring_site = WorldDef.RingSite.HALF_BURIED
	facts.is_guarded = true
	facts.location_type = WorldDef.LocationType.MOON
	var spec: DroneSetSpec = DroneSetBuilder.build(facts)
	for cue: PhotoCues.Cue in spec.cues:
		(
			assert_bool(DroneCueRules.is_drawn(spec, cue))
			. override_failure_message("cue %d not drawn" % cue)
			. is_true()
		)
	assert_int(spec.cues.size()).is_greater(10)


func test_cracks_show_on_dry_ground_without_heat() -> void:
	var dry: WorldFacts = _with(PhotoCues.Cue.CRACKED_EARTH)
	assert_array(_kinds(DroneSetBuilder.build(dry))).contains([&"crack"])
	dry.terrain = WorldDef.Terrain.DUNES
	assert_array(_kinds(DroneSetBuilder.build(dry))).not_contains([&"crack"])


func test_plants_follow_their_density() -> void:
	var dense: DroneSetSpec = DroneSetBuilder.build(_with(PhotoCues.Cue.DENSE_PLANTS))
	var facts: WorldFacts = _facts()
	facts.plants = WorldDef.Plants.SPARSE
	var sparse: DroneSetSpec = DroneSetBuilder.build(facts)
	assert_array(_kinds(dense)).contains([&"tree"])
	assert_array(_kinds(sparse)).contains([&"shrub"]).not_contains([&"tree", &"rock"])
	assert_array(_kinds(DroneSetBuilder.build(_facts()))).contains([&"rock"])
	assert_int(dense.props.size()).is_greater(sparse.props.size())
	var toxic: WorldFacts = _with(PhotoCues.Cue.DENSE_PLANTS)
	toxic.climate = WorldDef.Climate.TOXIC
	assert_array(_kinds(DroneSetBuilder.build(toxic))).contains([&"fungus"]).not_contains([&"tree"])


func test_animals_grow_with_their_presence() -> void:
	var counts: Array[int] = []
	for animals: int in [WorldDef.Animals.SIGNS, WorldDef.Animals.PRESENT, WorldDef.Animals.LARGE]:
		var facts: WorldFacts = _facts()
		facts.animals = animals as WorldDef.Animals
		var spec: DroneSetSpec = DroneSetBuilder.build(facts)
		counts.append(spec.props.size())
		assert_array(_kinds(spec)).contains([&"tracks", &"bones"])
		assert_bool(_kinds(spec).has(&"animal")).is_equal(animals != WorldDef.Animals.SIGNS)
	assert_bool(counts[0] < counts[1] and counts[1] < counts[2]).is_true()


func test_each_kind_of_water_has_its_own_prop() -> void:
	var kinds: Dictionary[int, StringName] = {
		WorldDef.Water.STANDING: &"pond",
		WorldDef.Water.RIVERS: &"river",
		WorldDef.Water.LAKE: &"lake",
		WorldDef.Water.SEA: &"sea",
	}
	for water: int in kinds:
		var facts: WorldFacts = _facts()
		facts.water = water as WorldDef.Water
		assert_array(_kinds(DroneSetBuilder.build(facts))).contains([kinds[water]])
	assert_array(_kinds(DroneSetBuilder.build(_facts()))).not_contains([&"pond", &"river"])


func test_worked_stone_shows_cut_blocks_and_ruins_show_walls() -> void:
	var worked: WorldFacts = _facts()
	worked.structures = WorldDef.Structures.WORKED_STONE
	var cut: Array[StringName] = _kinds(DroneSetBuilder.build(worked))
	assert_array(cut).contains([&"stone_block", &"carved_slab"]).not_contains([&"ruin_wall"])
	var ruins: WorldFacts = _facts()
	ruins.location_type = WorldDef.LocationType.RUINS
	assert_array(_kinds(DroneSetBuilder.build(ruins))).contains([&"ruin_wall", &"ruin_column"])


func test_strong_anomalies_show_more_lights_and_beams() -> void:
	var faint: DroneSetSpec = DroneSetBuilder.build(_with(PhotoCues.Cue.ODD_LIGHTS))
	var facts: WorldFacts = _facts()
	facts.anomaly = WorldDef.Anomaly.STRONG
	var strong: DroneSetSpec = DroneSetBuilder.build(facts)
	assert_array(_kinds(faint)).not_contains([&"light_beam"])
	assert_array(_kinds(strong)).contains([&"odd_light", &"light_beam"])
	assert_int(strong.props.size()).is_greater(faint.props.size())


func test_each_ring_site_changes_the_set_its_own_way() -> void:
	var expected: Dictionary[int, StringName] = {
		WorldDef.RingSite.LEDGE: &"ledge",
		WorldDef.RingSite.HALF_BURIED: &"mound",
		WorldDef.RingSite.CANOPY: &"canopy_leaves",
		WorldDef.RingSite.ICE_CAVE: &"ice_arch",
		WorldDef.RingSite.IN_WATER: &"ring_pool",
		WorldDef.RingSite.SEABED: &"seabed_roof",
		WorldDef.RingSite.SEALED_DOME: &"dome",
	}
	var open: DroneSetSpec = DroneSetBuilder.build(_facts())
	for site: int in expected:
		var facts: WorldFacts = _facts()
		facts.ring_site = site as WorldDef.RingSite
		var spec: DroneSetSpec = DroneSetBuilder.build(facts)
		assert_array(_kinds(spec)).contains([expected[site]])
		assert_bool(spec.to_array() == open.to_array()).is_false()
		assert_bool(DroneCueRules.is_drawn(spec, PhotoCues.Cue.RING_SITE)).is_true()
	assert_bool(DroneCueRules.is_drawn(open, PhotoCues.Cue.RING_SITE)).is_false()


func test_a_ledge_lifts_the_ring_and_a_buried_ring_sinks() -> void:
	var open: DroneSetSpec = DroneSetBuilder.build(_facts())
	var ledge: WorldFacts = _facts()
	ledge.ring_site = WorldDef.RingSite.LEDGE
	var buried: WorldFacts = _facts()
	buried.ring_site = WorldDef.RingSite.HALF_BURIED
	assert_float(DroneSetBuilder.build(ledge).ring_position.y).is_greater(open.ring_position.y)
	assert_float(DroneSetBuilder.build(buried).ring_position.y).is_less(open.ring_position.y)


func test_guards_stand_by_the_ring() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.build(_with(PhotoCues.Cue.GUARDS))
	var guards: int = 0
	for prop: DronePropSpec in spec.props:
		if prop.kind == &"guard":
			guards += 1
			var offset: Vector3 = prop.position - spec.ring_position
			assert_float(Vector2(offset.x, offset.z).length()).is_between(3.5, 6.0)
	assert_int(guards).is_greater_equal(3)


func test_props_keep_clear_of_the_ring_and_the_line_of_sight() -> void:
	var facts: WorldFacts = _with(PhotoCues.Cue.DENSE_PLANTS)
	facts.terrain = WorldDef.Terrain.BROKEN
	var spec: DroneSetSpec = DroneSetBuilder.build(facts)
	var ring := Vector2(spec.ring_position.x, spec.ring_position.z)
	for prop: DronePropSpec in spec.props:
		assert_float(Vector2(prop.position.x, prop.position.z).distance_to(ring)).is_greater(3.9)


func test_the_set_is_the_same_each_time_with_every_layer() -> void:
	var facts: WorldFacts = _with(PhotoCues.Cue.DENSE_PLANTS)
	facts.animals = WorldDef.Animals.PRESENT
	facts.water = WorldDef.Water.RIVERS
	facts.anomaly = WorldDef.Anomaly.STRONG
	var first: Array = DroneSetBuilder.build(facts).to_array()
	assert_bool(first == DroneSetBuilder.build(facts).to_array()).is_true()


func test_every_prop_kind_builds_nodes() -> void:
	var facts: WorldFacts = _facts()
	facts.plants = WorldDef.Plants.DENSE
	facts.animals = WorldDef.Animals.LARGE
	facts.water = WorldDef.Water.RIVERS
	facts.structures = WorldDef.Structures.RUINS
	facts.anomaly = WorldDef.Anomaly.STRONG
	facts.is_guarded = true
	facts.climate = WorldDef.Climate.ARID
	var kinds: Array[StringName] = []
	for site: int in WorldDef.RingSite.values():
		facts.ring_site = site as WorldDef.RingSite
		var spec: DroneSetSpec = DroneSetBuilder.build(facts)
		for kind: StringName in _kinds(spec):
			if not kinds.has(kind):
				kinds.append(kind)
		var root: Node3D = DroneSetRenderer.build(spec)
		assert_int(root.get_child_count()).is_greater(spec.props.size())
		root.free()
	facts.water = WorldDef.Water.SEA
	var sea: DroneSetSpec = DroneSetBuilder.build(facts)
	var lake: WorldFacts = _with(PhotoCues.Cue.WATER)
	lake.water = WorldDef.Water.LAKE
	for spec: DroneSetSpec in [sea, DroneSetBuilder.build(lake)]:
		for prop: DronePropSpec in spec.props:
			var node: Node3D = DroneSetRenderer._prop_mesh(prop)
			assert_int(node.get_child_count()).is_greater(0)
			node.free()
	assert_int(kinds.size()).is_greater(20)


func test_bright_ground_is_lit_less_than_dark_ground() -> void:
	var snow: DroneSetSpec = DroneSetBuilder.build(_with(PhotoCues.Cue.SNOW_ICE))
	var rock: DroneSetSpec = DroneSetBuilder.build(_facts())
	assert_float(snow.sun_energy).is_less(rock.sun_energy)
	assert_float(snow.ambient_energy).is_less(rock.ambient_energy)


func test_haze_tints_the_fog() -> void:
	var haze: DroneSetSpec = DroneSetBuilder.build(_with(PhotoCues.Cue.HAZE))
	var clear: DroneSetSpec = DroneSetBuilder.build(_facts())
	assert_float(haze.fog_density).is_greater_equal(0.02)
	assert_bool(haze.fog_color == haze.sky_horizon).is_false()
	assert_float(clear.fog_density).is_equal(0.0)
