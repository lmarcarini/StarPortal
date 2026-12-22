## Tests for the Gate hall's drone station (DroneStation3D): it stands in the hall once
## the Drone bay is built, the Drone rests on its pad until it flies, and it is empty with no Drone
## to fly.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The drone station)
extends GdUnitTestSuite

const HALL: PackedScene = preload("res://src/scenes/stations/gate_hall.tscn")


func test_the_hall_has_the_station_and_no_console_banks() -> void:
	var hall: Node = auto_free(HALL.instantiate())
	assert_int(hall.find_children("*", "DroneStation3D", true, false).size()).is_equal(1)
	assert_array(hall.find_children("ConsoleBody*", "", true, false)).is_empty()


func test_the_drone_is_on_the_pad_only_while_docked() -> void:
	var station: DroneStation3D = auto_free(DroneStation3D.new())
	for status: DroneStation3D.Status in DroneStation3D.Status.values():
		station.show_status(status)
		assert_int(station.get_status()).is_equal(status)
		var docked: bool = status == DroneStation3D.Status.DOCKED
		assert_bool(station.get_drone().visible).is_equal(docked)
		assert_bool(station.visible).is_equal(status != DroneStation3D.Status.UNBUILT)


func test_the_status_follows_the_drone() -> void:
	var state: GameState = ClassicStart.new_game(1)
	state.probes.rack = 1
	assert_int(DroneStation3D.status_of(state, false)).is_equal(DroneStation3D.Status.DOCKED)
	assert_int(DroneStation3D.status_of(state, true)).is_equal(DroneStation3D.Status.AWAY)
	state.probes.rack = 0
	assert_int(DroneStation3D.status_of(state, false)).is_equal(DroneStation3D.Status.EMPTY)
	assert_int(DroneStation3D.status_of(null, false)).is_equal(DroneStation3D.Status.UNBUILT)


## Nothing stands there, and nobody works there, until the Drone bay is built.
func test_no_station_until_the_drone_bay_is_built() -> void:
	var state: GameState = ClassicStart.new_game(1)
	state.probes.rack = 1
	var nobody: Array[StringName] = []
	assert_dict(RampCrew.post_crew(state, nobody, RampCrew.POSTS)).contains_keys(
		[RampCrew.STATION_POST]
	)
	for room: RoomState in state.base.rooms:
		room.installations.clear()
	assert_int(DroneStation3D.status_of(state, false)).is_equal(DroneStation3D.Status.UNBUILT)
	assert_dict(RampCrew.post_crew(state, nobody, RampCrew.POSTS)).not_contains_keys(
		[RampCrew.STATION_POST]
	)
