class_name DroneRingLayer
extends DroneSetLayer
## The Ring, standing on level ground in front of the camera, and the Drone's eye: low over the
## ground, looking at the Ring from a few metres off a random side. Later cards place the Ring
## on a ledge, half buried or in water and add guards.
## Bible: docs/content/act1-locations.md section 6 (way 1)


func layer_id() -> StringName:
	return &"ring"


func apply(_facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	spec.ring_position = Vector3(0, spec.ground_height(0, 0), 0)
	spec.ring_yaw = rng.randf_range(-0.5, 0.5)
	var side: float = rng.randf_range(-0.6, 0.6)
	var distance: float = rng.randf_range(11.0, 14.0)
	var eye := Vector3(sin(side) * distance, 0.0, cos(side) * distance)
	eye.y = spec.ground_height(eye.x, eye.z) + rng.randf_range(2.6, 3.6)
	spec.camera_position = eye
	spec.camera_target = spec.ring_position + Vector3(0, spec.ring_radius * 0.9, 0)
