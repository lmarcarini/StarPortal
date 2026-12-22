## Tests for the send-off on the Gate hall's ramp (RampSendOff): who is already on the ramp has no
## form-up leg, latecomers hurry from the door, the team walks in together a step apart, and the
## whole send-off never takes more than eight seconds, even from far away.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal view)
extends GdUnitTestSuite

const RAMP: PackedVector3Array = [Vector3(0, 0.9, 1.1), Vector3(0, 0, 8.1)]
const DOOR: Vector3 = Vector3(-13.6, 0, 1.3)


func _slots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i: int in 4:
		out.append(RAMP[0].lerp(RAMP[1], 0.3 + 0.18 * i))
	return out


func test_members_on_the_ramp_only_walk_in() -> void:
	var slots: Array[Vector3] = _slots()
	var legs: Array[Array] = RampSendOff.plan(slots, slots, RAMP, 1.3)
	assert_int(legs.size()).is_equal(4)
	for i: int in 4:
		assert_object(legs[i][0]).is_null()
		var walk_in: RampSendOff.Leg = legs[i][1]
		assert_vector(walk_in.path[0]).is_equal(slots[i])
		assert_float(walk_in.delay).is_equal_approx(RampSendOff.STAGGER * i, 0.001)


func test_latecomers_hurry_from_the_door_then_all_walk_in_together() -> void:
	var slots: Array[Vector3] = _slots()
	var starts: Array[Vector3] = [slots[0], DOOR, DOOR + Vector3(0, 0, 0.6), slots[3]]
	var legs: Array[Array] = RampSendOff.plan(starts, slots, RAMP, 1.3)
	assert_object(legs[0][0]).is_null()
	var hurry: RampSendOff.Leg = legs[1][0]
	assert_vector(hurry.path[0]).is_equal(DOOR)
	assert_vector(hurry.path[hurry.path.size() - 1]).is_equal(slots[1])
	assert_float(hurry.speed).is_greater(RampSendOff.SPEED)
	var starts_up: Array[float] = []
	for i: int in 4:
		var first: RampSendOff.Leg = legs[i][0]
		var second: RampSendOff.Leg = legs[i][1]
		var arrive: float = 0.0
		if first != null:
			arrive = RampCrew.length(first.path) / first.speed
		starts_up.append(arrive + second.delay)
	for i: int in range(1, 4):
		assert_float(starts_up[i] - starts_up[i - 1]).is_equal_approx(RampSendOff.STAGGER, 0.001)


func test_the_send_off_takes_at_most_eight_seconds() -> void:
	var slots: Array[Vector3] = _slots()
	var far: Vector3 = Vector3(-40, 0, 20)
	var starts: Array[Vector3] = [far, far, far, far]
	var legs: Array[Array] = RampSendOff.plan(starts, slots, RAMP, 1.3)
	assert_float(RampSendOff.duration(legs)).is_less_equal(RampSendOff.MAX_SECONDS)
	var near: Array[Array] = RampSendOff.plan(slots, slots, RAMP, 1.3)
	assert_float(RampSendOff.duration(near)).is_less_equal(RampSendOff.MAX_SECONDS)


func test_the_way_home_comes_out_of_the_horizon_to_the_door() -> void:
	var path: PackedVector3Array = RampSendOff.home_path(RAMP, DOOR, 0, 1.3)
	assert_float(path[0].z).is_less(RAMP[0].z)
	assert_vector(path[path.size() - 1]).is_equal(DOOR)


## Both ways round the ramp go past the end of the guard rails before they turn to the door.
func test_walks_between_the_ramp_and_the_door_clear_the_guard_rails() -> void:
	var clear: float = RAMP[1].z + RampSendOff.RAIL_CLEAR
	for i: int in 4:
		var home: PackedVector3Array = RampSendOff.home_path(RAMP, DOOR, i, 1.3)
		assert_float(home[home.size() - 2].z).is_equal_approx(clear, 0.001)
	var slots: Array[Vector3] = _slots()
	var starts: Array[Vector3] = [DOOR, DOOR, DOOR, DOOR]
	for pair: Array in RampSendOff.plan(starts, slots, RAMP, 1.3):
		var hurry: RampSendOff.Leg = pair[0]
		assert_float(hurry.path[1].z).is_equal_approx(clear, 0.001)
