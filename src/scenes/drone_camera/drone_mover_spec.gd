class_name DroneMoverSpec
extends RefCounted
## One thing that moves far off in a Drone set (DroneMotionLayer): a flock of birds, or a sheet
## of dust, blown snow, mist or rain. Plain data, drawn by DroneMotionMesh.
## Bible: docs/content/act1-locations.md section 6 (way 1, things that move)

var kind: StringName = &""
## The middle of a flock's circle, or the foot of a sheet (its y is the ground's there).
var position: Vector3 = Vector3.ZERO
## A sheet's width and height, or a bird's wingspan and length (m).
var size: Vector2 = Vector2.ONE
## Birds in the flock.
var count: int = 1
var color: Color = Color.WHITE
## Where in its movement it starts, so no two move together.
var phase: float = 0.0


## The mover as plain values.
func to_array() -> Array:
	return [
		kind,
		position.snappedf(0.01),
		size.snappedf(0.01),
		count,
		color.to_html(),
		snappedf(phase, 0.01)
	]
