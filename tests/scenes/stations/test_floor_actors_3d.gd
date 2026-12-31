## Tests for the 3D floor (M5-04): on a 3D station the floor's people and props are 3D figures
## on fixed paths (the 2D layer draws nothing); a team walks from the blast door up the ramp
## into the horizon; idle staff stand at the consoles; props show while their cue plays.
## Bible: docs/content/interface-reference.md section 7
extends GdUnitTestSuite

const SCENE: PackedScene = preload("res://src/ui/station/station_scene.tscn")

var _station: StationScene = null
var _floor: FloorActors = null


func before_test() -> void:
	Station3D.force_enabled = true
	Station3D.skip_lightmaps = true
	_station = SCENE.instantiate() as StationScene
	add_child(_station)
	_station.size = Vector2(1920, 1080)
	_station.setup(Registry.get_def(&"station_gate") as StationSceneDef)
	_floor = FloorActors.new()
	_station.add_layer(_floor, 35)
	_floor.bind(_station)


func after_test() -> void:
	Station3D.force_enabled = false
	Station3D.skip_lightmaps = false
	_station.free()


func test_the_floor_is_3d() -> void:
	assert_object(_floor.get_floor_3d()).is_not_null()


func test_a_team_walks_from_the_door_up_the_ramp_into_the_horizon() -> void:
	var view: Station3D = _station.get_3d()
	var path: PackedVector3Array = FloorPaths3D.path_of(view, Actor.Route.OUT, &"")
	var door: Vector3 = view.marker(&"door_left").global_position
	assert_float(path[0].distance_to(door)).is_less(0.01)
	assert_float(path[path.size() - 1].z).is_less(path[1].z)
	_floor.play(ActorCues.Cue.TEAM_OUT, 4)
	_floor.advance(3.0)
	_floor.get_floor_3d().refresh()
	# The hall's TeamOnRamp draws teams as staff sprites (M8-04): no mannequins for them.
	assert_int(_floor.get_floor_3d().shown_figures()).is_equal(0)


func test_the_crossing_mannequin_is_not_shown() -> void:
	var walker := Actor.new()
	walker.route = Actor.Route.CROSS
	walker.figure = 0
	walker.duration = ActorCues.CROSS_SECONDS
	_floor._crosser = walker
	walker.advance(1.0)
	_floor.get_floor_3d().refresh()
	assert_int(_floor.get_floor_3d().shown_figures()).is_equal(0)


func test_props_show_while_their_cue_plays() -> void:
	_floor.play(ActorCues.Cue.DRONE_OUT)
	_floor.advance(0.5)
	_floor.get_floor_3d().refresh()
	assert_array(_floor.get_floor_3d().shown_props()).contains([Props.Kind.DRONE])


func test_idle_staff_stand_at_their_spots() -> void:
	var view: Station3D = _station.get_3d()
	var at: Vector3 = FloorPaths3D.path_of(view, Actor.Route.STAND, &"console_left")[0]
	assert_float(at.x).is_less(0.0)
	assert_float(at.y).is_equal(0.0)


## Staff idle at the consoles and the door are not drawn as mannequins (playtest 2026-12-09).
func test_idle_staff_have_no_mannequins() -> void:
	var idle := Actor.new()
	idle.route = Actor.Route.STAND
	idle.figure = FigureSprite.Kind.SCIENTIST
	idle.spot = &"console_left"
	_floor.get_idle().append(idle)
	_floor.get_floor_3d().refresh()
	assert_int(_floor.get_floor_3d().shown_figures()).is_equal(0)


## The ramp climbs to the Ring's inner edge, so a team walks into the hole, not through the
## band (owner report 2026-12-16).
func test_the_ramp_meets_the_hole_at_the_rings_inner_edge() -> void:
	var view: Station3D = _station.get_3d()
	var ring: Vector3 = view.marker(&"ring_inner").global_position
	var path: PackedVector3Array = FloorPaths3D.path_of(view, Actor.Route.RAMP_UP, &"")
	var edge: float = ring.y - RingMesh.R_IN
	assert_float(path[1].y).is_equal_approx(edge, 0.05)
	assert_float(path[2].y).is_equal_approx(edge, 0.05)
	assert_float(path[2].z).is_less(ring.z)


## The walk bob moves the mannequin's parts, never the figure: it keeps the ramp's height.
func test_a_walking_mannequin_keeps_its_height() -> void:
	var figure: Figure3D = Figure3D.new()
	add_child(figure)
	figure.position = Vector3(0, 1.5, 2.0)
	figure.set_pose(0.3, true)
	assert_float(figure.position.y).is_equal(1.5)
	figure.free()


## Nobody walks through the ramp's guard rails or an artefact in the hall: not a team going out,
## nor one coming home.
func test_no_way_to_or_from_the_ramp_crosses_its_rails_or_an_artefact() -> void:
	var view: Station3D = _station.get_3d()
	var rails: Array[AABB] = []
	for node: Node in view.get_root().find_children("RampRail*", "MeshInstance3D", true, false):
		var rail: MeshInstance3D = node as MeshInstance3D
		rails.append((rail.global_transform * rail.get_aabb()).grow(0.1))
	assert_array(rails).has_size(4)
	var ways: Array[PackedVector3Array] = [
		FloorPaths3D.path_of(view, Actor.Route.OUT, &""),
		FloorPaths3D.path_of(view, Actor.Route.IN, &""),
	]
	var marker: Path3D = view.marker(&"ramp") as Path3D
	var ramp := PackedVector3Array()
	for i: int in marker.curve.point_count:
		ramp.append(marker.global_transform * marker.curve.get_point_position(i))
	for i: int in 4:
		var door: Vector3 = view.marker(&"door_left").global_position
		ways.append(RampSendOff.home_path(ramp, door, i, 1.3))
	for way: PackedVector3Array in ways:
		for i: int in range(1, way.size()):
			for rail: AABB in rails:
				var from: Vector3 = Vector3(way[i - 1].x, rail.get_center().y, way[i - 1].z)
				var to: Vector3 = Vector3(way[i].x, rail.get_center().y, way[i].z)
				assert_that(rail.intersects_segment(from, to)).is_null()
			for spot: Vector3 in HallArtefacts.SPOTS:
				var near: Vector3 = Geometry3D.get_closest_point_to_segment(
					spot, way[i - 1], way[i]
				)
				assert_float(near.distance_to(spot)).is_greater(1.2)


## Plays an incursion's cue until its last intruder is in the hall.
func _raid() -> Array[OssarIntruder]:
	return _raid_at(4.0)


## The intruders in the hall [param seconds] into an incursion's cue.
func _raid_at(seconds: float) -> Array[OssarIntruder]:
	_floor.play(ActorCues.Cue.INTRUDERS)
	_floor.advance(seconds)
	_floor.get_floor_3d().refresh()
	return _floor.get_floor_3d().get_intruders()


func test_intruders_are_ossar_led_by_a_warden() -> void:
	assert_array(_raid()).has_size(3)
	var roles: Array[String] = []
	for index: int in 3:
		var record: Dictionary = OssarIntruder.record_of(index)
		assert_str(str(record["people"])).is_equal("ossar")
		roles.append(str(record["role"]))
	assert_array(roles).is_equal(["warden", "acolyte", "acolyte"])


func test_intruders_stand_side_by_side_with_reduced_motion() -> void:
	Settings.set_value(&"display", &"ambient_movement", false)
	var intruders: Array[OssarIntruder] = _raid_at(0.5)
	Settings.set_value(&"display", &"ambient_movement", true)
	var floor_3d: FloorActors3D = _floor.get_floor_3d()
	floor_3d.advance(1.0)
	var start: Vector3 = intruders[0].position
	floor_3d.advance(1.0)
	assert_vector(intruders[0].position).is_equal(start)
	assert_float(intruders[0].position.distance_to(intruders[1].position)).is_greater(1.0)
	_floor.advance(10.0)
	floor_3d.advance(0.1)
	assert_int(floor_3d.shown_figures()).is_equal(0)


func test_intruders_walk_out_at_the_blast_door_after_the_cue() -> void:
	var intruders: Array[OssarIntruder] = _raid()
	var start: Vector3 = intruders[0].position
	_floor.advance(10.0)
	assert_bool(_floor.is_busy()).is_false()
	var floor_3d: FloorActors3D = _floor.get_floor_3d()
	floor_3d.advance(5.0)
	assert_int(floor_3d.shown_figures()).is_equal(3)
	assert_float(intruders[0].position.distance_to(start)).is_greater(5.0)
	floor_3d.advance(60.0)
	assert_int(floor_3d.shown_figures()).is_equal(0)


func test_intruders_are_mannequins_without_3d_people() -> void:
	var intruder: OssarIntruder = _raid()[0]
	assert_object(intruder.get_body()).is_not_null()
	Settings.set_value(&"display", PeopleStyle.SETTING, false)
	assert_object(intruder.get_body()).is_null()
	Settings.set_value(&"display", PeopleStyle.SETTING, true)
	assert_object(intruder.get_body()).is_not_null()
