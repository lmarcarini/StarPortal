class_name DroneSweepRules
extends RefCounted
## The Drone's one pre-set sweep of a set (docs/content/location-record.md section 4, Step 3):
## it comes out of the Ring looking away from it, rises and flies out to the set's eye
## (DroneSetSpec.camera_position) while turning round, holds on the set's framing (the photo,
## at PHOTO_AT), then drifts sideways round the Ring. Each pose is a position with a yaw and a
## pitch; the rotor wobble is added on top. Pure static.
## Bible: docs/content/location-record.md section 4 (Step 3)

## Seconds the sweep lasts.
const SECONDS: float = 13.0
## Share of the sweep at which the photo is taken (the set's own framing).
const PHOTO_AT: float = 0.55
## Share of the sweep at which a lost Drone's feed cuts (after the photo).
const LOSS_AT: float = 0.78
## How far the Drone drifts round the Ring after the photo, in radians.
const DRIFT: float = 0.45
## Rotor wobble: its size in radians and metres.
const WOBBLE_ANGLE: float = 0.012
const WOBBLE_HEIGHT: float = 0.06


## One pose: where the Drone is and where it looks.
class Pose:
	extends RefCounted
	## Position.
	var position: Vector3 = Vector3.ZERO
	## Heading in radians (0 looks down -Z, like Godot's cameras).
	var yaw: float = 0.0
	## Tilt in radians (negative looks down).
	var pitch: float = 0.0

	## The camera transform of this pose.
	func transform() -> Transform3D:
		var basis := Basis.from_euler(Vector3(pitch, yaw, 0.0))
		return Transform3D(basis, position)


## The pose at share [param t] (0 to 1) of the sweep over [param spec], without the wobble.
static func pose_at(spec: DroneSetSpec, t: float) -> Pose:
	var keys: Array[Pose] = key_poses(spec)
	var times: Array[float] = [0.0, 0.25, PHOTO_AT, 1.0]
	var at: float = clampf(t, 0.0, 1.0)
	var index: int = 0
	while index < times.size() - 2 and at > times[index + 1]:
		index += 1
	var share: float = (at - times[index]) / (times[index + 1] - times[index])
	return _blend(keys[index], keys[index + 1], _ease(share))


## The four key poses of [param spec]: out of the Ring, rising, the set's framing, the drift.
static func key_poses(spec: DroneSetSpec) -> Array[Pose]:
	var centre: Vector3 = spec.ring_position + Vector3(0, spec.ring_radius * 0.95, 0)
	var outward: Vector3 = spec.camera_position - spec.ring_position
	outward.y = 0.0
	outward = outward.normalized() if outward.length() > 0.01 else Vector3.BACK
	var framing: Pose = _looking(spec.camera_position, spec.camera_target)
	var out_of_ring: Pose = _looking(centre + outward * 0.6, centre + outward * 10.0)
	var rising := Pose.new()
	rising.position = centre.lerp(spec.camera_position, 0.6) + Vector3(0, 2.5, 0)
	rising.yaw = out_of_ring.yaw + PI * 0.8
	rising.pitch = -0.2
	var drift := Pose.new()
	var arm: Vector3 = spec.camera_position - spec.ring_position
	drift.position = spec.ring_position + arm.rotated(Vector3.UP, DRIFT) + Vector3(0, 1.2, 0)
	var drifted: Pose = _looking(drift.position, spec.camera_target)
	drift.yaw = drifted.yaw
	drift.pitch = drifted.pitch
	framing.yaw = _near(framing.yaw, rising.yaw)
	drift.yaw = _near(drift.yaw, framing.yaw)
	return [out_of_ring, rising, framing, drift]


## The rotor wobble at [param seconds] into the flight: a pose offset to add.
static func wobble(seconds: float) -> Pose:
	var offset := Pose.new()
	offset.position.y = sin(seconds * 2.1) * WOBBLE_HEIGHT
	offset.yaw = sin(seconds * 0.9 + 1.0) * WOBBLE_ANGLE
	offset.pitch = sin(seconds * 1.7) * WOBBLE_ANGLE
	return offset


## The heading of [param yaw] as compass degrees, 0 to 360 (0 is -Z).
static func heading_degrees(yaw: float) -> float:
	return fposmod(-rad_to_deg(yaw), 360.0)


static func _looking(from: Vector3, to: Vector3) -> Pose:
	var pose := Pose.new()
	pose.position = from
	var direction: Vector3 = to - from
	if direction.length() < 0.001:
		return pose
	pose.yaw = atan2(-direction.x, -direction.z)
	pose.pitch = atan2(direction.y, Vector2(direction.x, direction.z).length())
	return pose


static func _blend(from: Pose, to: Pose, share: float) -> Pose:
	var pose := Pose.new()
	pose.position = from.position.lerp(to.position, share)
	pose.yaw = lerpf(from.yaw, to.yaw, share)
	pose.pitch = lerpf(from.pitch, to.pitch, share)
	return pose


## [param angle] moved by whole turns to within half a turn of [param reference].
static func _near(angle: float, reference: float) -> float:
	return reference + wrapf(angle - reference, -PI, PI)


static func _ease(share: float) -> float:
	return share * share * (3.0 - 2.0 * share)
