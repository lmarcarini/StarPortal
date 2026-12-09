## Tests for the teams' ground photos (M15-05): the camera angles come from the world and the
## trip's index alone, differ from the Drone's and between trips, stand at eye height with
## nothing between the camera and the Ring; the record's strip lists the trips that have photos
## (newest first); under a real display driver (xvfb-run) a ground photo renders.
## Bible: docs/content/act1-locations.md section 6 (ground photos)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")


func _facts(id: StringName) -> WorldFacts:
	var facts := WorldFacts.new()
	facts.world_id = id
	facts.terrain = WorldDef.Terrain.BROKEN
	facts.structures = WorldDef.Structures.RUINS
	facts.plants = WorldDef.Plants.DENSE
	facts.is_guarded = true
	return facts


func test_a_pose_is_the_same_every_time() -> void:
	var facts: WorldFacts = _facts(&"ground_a")
	for index: int in 3:
		assert_array(DroneGroundPose.trip(facts, index).to_array()).is_equal(
			DroneGroundPose.trip(facts, index).to_array()
		)
		assert_array(DroneGroundPose.landmark(facts, index).to_array()).is_equal(
			DroneGroundPose.landmark(facts, index).to_array()
		)


func test_poses_differ_from_the_drone_and_between_trips() -> void:
	var facts: WorldFacts = _facts(&"ground_b")
	var drone: DroneSetSpec = DroneSetBuilder.build(facts)
	var zero: DroneSetSpec = DroneGroundPose.trip(facts, 0)
	var one: DroneSetSpec = DroneGroundPose.trip(facts, 1)
	var close: DroneSetSpec = DroneGroundPose.landmark(facts, 0)
	assert_vector(zero.camera_position).is_not_equal(drone.camera_position)
	assert_vector(zero.camera_position).is_not_equal(one.camera_position)
	assert_vector(close.camera_position).is_not_equal(zero.camera_position)
	(
		assert_array(zero.props.map(func(p: DronePropSpec) -> Array: return p.to_array()))
		. is_equal(drone.props.map(func(p: DronePropSpec) -> Array: return p.to_array()))
	)


func test_the_eye_is_at_a_persons_height_and_looks_at_the_ring_or_the_landmark() -> void:
	var facts: WorldFacts = _facts(&"ground_c")
	for index: int in 4:
		var spec: DroneSetSpec = DroneGroundPose.trip(facts, index)
		var ground: float = spec.ground_height(spec.camera_position.x, spec.camera_position.z)
		assert_float(spec.camera_position.y - ground).is_equal_approx(
			DroneGroundPose.EYE_HEIGHT, 0.01
		)
		assert_vector(spec.camera_target).is_equal(DroneGroundPose.ring_target(spec))
		var close: DroneSetSpec = DroneGroundPose.landmark(facts, index)
		var landmark: DronePropSpec = DroneGroundPose.landmark_prop(close)
		assert_object(landmark).is_not_null()
		assert_float(close.camera_target.x).is_equal_approx(landmark.position.x, 0.001)


func test_a_world_without_a_landmark_prop_has_the_ring_close_up() -> void:
	var facts := WorldFacts.new()
	facts.world_id = &"ground_d"
	var spec: DroneSetSpec = DroneGroundPose.landmark(facts, 0)
	assert_object(DroneGroundPose.landmark_prop(spec)).is_null()
	assert_vector(spec.camera_target).is_equal(DroneGroundPose.ring_target(spec))
	var distance: float = spec.camera_position.distance_to(spec.ring_position)
	assert_float(distance).is_less(8.0)


func test_a_blocking_prop_on_the_line_is_seen() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.build(_facts(&"ground_e"))
	spec.props.clear()
	var eye := Vector3(0, 1.7, 10)
	var target: Vector3 = DroneGroundPose.ring_target(spec)
	assert_bool(DroneGroundPose.is_open(spec, eye, target, 3.0)).is_true()
	spec.props.append(DronePropSpec.create(&"rock", Vector3(0, 0, 6), Vector3(2, 2, 2), Color.GRAY))
	assert_bool(DroneGroundPose.is_open(spec, eye, target, 3.0)).is_false()
	spec.props.clear()
	spec.props.append(
		DronePropSpec.create(&"rock", Vector3(0.3, 0, 10), Vector3(2, 2, 2), Color.GRAY)
	)
	assert_bool(DroneGroundPose.is_open(spec, eye, target, 3.0)).is_false()


func test_the_strip_lists_trips_with_photos_newest_first() -> void:
	var state: GameState = Fixture.state()
	var world: StringName = Fixture.WORLD_ID
	for number: int in 5:
		var page := TripPage.new()
		page.number = number + 1
		page.world_id = world
		page.photo_pose = number
		page.outcome = "lost" if number == 4 else "success"
		state.expeditions.trips.append(page)
	var pages: Array[TripPage] = GroundPhotoStrip.pages_with_photos(state, world)
	assert_int(pages.size()).is_equal(GroundPhotoStrip.SHOWN_TRIPS)
	assert_int(pages[0].photo_pose).is_equal(3)
	assert_int(pages[2].photo_pose).is_equal(1)
	var strip: GroundPhotoStrip = auto_free(GroundPhotoStrip.new())
	add_child(strip)
	strip.show_world(state, world)
	assert_bool(strip.visible).is_true()
	assert_int(strip.get_captions().size()).is_greater(0)
	strip.show_world(state, &"another_world")
	assert_bool(strip.visible).is_false()


func test_saved_ground_photos_have_their_own_files() -> void:
	var trip: String = DronePhotoRules.ground_path(&"w", 2, false)
	var close: String = DronePhotoRules.ground_path(&"w", 2, true)
	assert_str(trip).is_not_equal(close)
	assert_str(trip).is_not_equal(DronePhotoRules.path_of(&"w"))
	assert_str(DronePhotoRules.ground_stamp("Nowhere", 3, "01 Jan")).starts_with("T-3")


func test_a_ground_photo_renders() -> void:
	var facts: WorldFacts = _facts(&"ground_f")
	var camera: DroneCamera = auto_free(DroneCamera.new())
	add_child(camera)
	var image: Image = await camera.capture(DroneGroundPose.trip(facts, 0), "T-1")
	if not DroneCamera.can_render():
		assert_object(image).is_null()
		return
	assert_int(image.get_width()).is_equal(DronePhotoRules.SIZE.x)
	assert_bool(image.get_pixel(160, 10) != image.get_pixel(160, 230)).is_true()
