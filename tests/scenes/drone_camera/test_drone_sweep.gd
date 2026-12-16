## Tests for DroneSweepRules (2026-12-13): the sweep starts at the Ring looking away from it,
## holds the set's own framing at PHOTO_AT (so the photo is the framing the record has always
## used), turns smoothly with no jump, and the compass reads the heading.
## Bible: docs/content/location-record.md section 4 (Step 3)
extends GdUnitTestSuite


func _spec() -> DroneSetSpec:
	var spec := DroneSetSpec.new()
	spec.ring_position = Vector3(0, 0, 0)
	spec.ring_radius = 2.6
	spec.camera_position = Vector3(4, 3, 12)
	spec.camera_target = Vector3(0, 2.3, 0)
	return spec


func test_starts_at_the_ring_looking_away() -> void:
	var spec: DroneSetSpec = _spec()
	var pose: DroneSweepRules.Pose = DroneSweepRules.pose_at(spec, 0.0)
	var centre: Vector3 = spec.ring_position + Vector3(0, spec.ring_radius * 0.95, 0)
	assert_float(pose.position.distance_to(centre)).is_less(1.0)
	var forward: Vector3 = -pose.transform().basis.z
	var outward: Vector3 = (spec.camera_position - spec.ring_position) * Vector3(1, 0, 1)
	assert_float(forward.dot(outward.normalized())).is_greater(0.9)


func test_photo_holds_the_sets_framing() -> void:
	var spec: DroneSetSpec = _spec()
	var pose: DroneSweepRules.Pose = DroneSweepRules.pose_at(spec, DroneSweepRules.PHOTO_AT)
	assert_vector(pose.position).is_equal_approx(spec.camera_position, Vector3.ONE * 0.001)
	var forward: Vector3 = -pose.transform().basis.z
	var wanted: Vector3 = (spec.camera_target - spec.camera_position).normalized()
	assert_float(forward.dot(wanted)).is_greater(0.999)


func test_turns_without_jumps() -> void:
	var spec: DroneSetSpec = _spec()
	var last: DroneSweepRules.Pose = DroneSweepRules.pose_at(spec, 0.0)
	for step: int in range(1, 101):
		var pose: DroneSweepRules.Pose = DroneSweepRules.pose_at(spec, step / 100.0)
		assert_float(absf(pose.yaw - last.yaw)).is_less(0.2)
		assert_float(pose.position.distance_to(last.position)).is_less(1.0)
		last = pose


func test_heading() -> void:
	assert_float(DroneSweepRules.heading_degrees(0.0)).is_equal_approx(0.0, 0.001)
	assert_float(DroneSweepRules.heading_degrees(-PI / 2.0)).is_equal_approx(90.0, 0.001)
