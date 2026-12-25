## Tests for the authored set pieces (M15-04): each of the ten authored worlds names its set
## piece and its set holds the piece's props; a world without one gets none; the Drone's view of
## the Ring stays open; the Ring is lifted on LANTERN's platform; every piece builds nodes.
## Bible: docs/content/act1-locations.md section 6 (way 2, authored set pieces)
extends GdUnitTestSuite

const _PIECES: Dictionary[StringName, StringName] = {
	&"sill": &"sill_slab",
	&"milestone": &"bronze_peg",
	&"glassfield": &"glass_ring",
	&"bellworks": &"broken_bell",
	&"lantern": &"lantern_platform",
	&"shrine": &"shrine_figure",
	&"crown": &"garden_dome",
	&"threshold": &"deep_light",
	&"cenotaph": &"marker_ring",
	&"barrow": &"burned_house",
}


func _spec(file: StringName) -> DroneSetSpec:
	var def: WorldDef = load("res://data/gate/worlds/%s.tres" % file) as WorldDef
	return DroneSetBuilder.build(WorldFacts.from_def(def))


func _count(spec: DroneSetSpec, kind: StringName) -> int:
	return spec.props.filter(func(p: DronePropSpec) -> bool: return p.kind == kind).size()


func test_each_authored_world_has_its_piece() -> void:
	for file: StringName in _PIECES:
		var spec: DroneSetSpec = _spec(file)
		assert_bool(spec.layer_ids.has(&"set_piece")).is_true()
		assert_int(_count(spec, _PIECES[file])).is_greater(0)


func test_a_world_without_a_piece_places_none() -> void:
	var facts := WorldFacts.new()
	facts.world_id = &"plain"
	var spec: DroneSetSpec = DroneSetBuilder.build(facts)
	for kind: StringName in _PIECES.values():
		assert_int(_count(spec, kind)).is_equal(0)


func test_a_set_is_the_same_every_time() -> void:
	for file: StringName in _PIECES:
		assert_array(_spec(file).to_array()).is_equal(_spec(file).to_array())


func test_the_ring_site_layer_runs_after_the_piece() -> void:
	var ids: Array[StringName] = _spec(&"sill").layer_ids
	assert_int(ids.find(&"set_piece")).is_less(ids.find(&"ring_site"))


func test_lantern_lifts_the_ring_and_the_drone() -> void:
	var spec: DroneSetSpec = _spec(&"lantern")
	assert_float(spec.ring_position.y).is_equal(DroneSetPieceSites.PLATFORM_HEIGHT)
	assert_float(spec.camera_position.y).is_greater(spec.ring_position.y)
	assert_float(spec.camera_target.y).is_greater(spec.ring_position.y)


func test_the_view_of_the_ring_is_open() -> void:
	for file: StringName in _PIECES:
		var spec: DroneSetSpec = _spec(file)
		for prop: DronePropSpec in spec.props:
			if prop.kind in [&"sill_slab", &"shrine_figure", &"broken_bell"]:
				var flat := Vector2(prop.position.x, prop.position.z)
				var from := Vector2(spec.camera_position.x, spec.camera_position.z)
				var to := Vector2(spec.ring_position.x, spec.ring_position.z)
				var line: Vector2 = Geometry2D.get_closest_point_to_segment(flat, from, to)
				assert_float(flat.distance_to(line)).is_greater(1.0)


func test_crowns_dome_closes_over_the_whole_ring() -> void:
	var spec: DroneSetSpec = _spec(&"crown")
	var dome: DronePropSpec = null
	for prop: DronePropSpec in spec.props:
		if prop.kind == &"dome":
			dome = prop
	var root: Node3D = auto_free(DroneSetRenderer.build(spec))
	var ring := root.get_node(^"Ring/Model") as MeshInstance3D
	var ring_at: Transform3D = (root.get_node(^"Ring") as Node3D).transform * ring.transform
	var furthest: float = 0.0
	for surface: int in ring.mesh.get_surface_count():
		var points: PackedVector3Array = ring.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for point: Vector3 in points:
			var from_middle: Vector3 = (ring_at * point - dome.position) / (dome.size * 0.5)
			furthest = maxf(furthest, from_middle.length())
	# The glass has few, flat faces, which cut in to 0.87 of the round shape.
	assert_float(furthest).is_less(0.87)


func test_every_piece_builds_nodes() -> void:
	for file: StringName in _PIECES:
		var root: Node3D = DroneSetRenderer.build(_spec(file))
		assert_int(root.get_child_count()).is_greater(4)
		root.free()
