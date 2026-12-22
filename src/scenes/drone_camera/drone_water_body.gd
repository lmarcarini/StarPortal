class_name DroneWaterBody
extends RefCounted
## The large water of a Drone set, as plain data: a sea from a shore past the Ring out to the
## horizon, a lake with a far bank, or a river winding away across the land. It says how far a
## place is inside the water and cuts the ground down to hold it, so the water lies in the land
## instead of on it. Written by DroneWaterLayer, drawn by DroneWaterMesh.
## Bible: docs/content/act1-locations.md section 6 (way 1, paths and water)

enum Kind { SEA, LAKE, RIVER }

## How far a lake reaches from its near shore, and half its breadth (m).
const LAKE_LENGTH: float = 250.0
const LAKE_HALF_BREADTH: float = 210.0
## Width of the bank (m), and how much wider it is for each metre from the Ring (the far
## ground's vertices stand further apart).
const BANK: float = 5.0
const BANK_WIDEN: float = 0.045
## The ground under the Ring is left alone to the first distance, and cut freely from the second.
const RING_GROUND: Vector2 = Vector2(4.0, 7.0)
## Depth at the water's edge, and further in.
const SHALLOW: float = 0.4
const DEEP: float = 3.5

var kind: Kind = Kind.SEA
## Height of the surface.
var level: float = 0.0
## The way from the Ring to the shore (radians, from +x turning towards +z), and how far.
var toward: float = 0.0
var shore: float = 17.0
## A river's line.
var course: DroneCourse = null
var color: Color = Color.STEEL_BLUE
## How much of the surface is broken ice, 0 to 1.
var ice: float = 0.0


## How far [param at] (x and z) is inside the water, in metres (negative on land).
func edge(at: Vector2) -> float:
	if kind == Kind.RIVER:
		return course.edge(at)
	var out := Vector2.from_angle(toward)
	var ahead: float = at.dot(out) - shore
	var aside: float = at.dot(out.orthogonal())
	var bays: float = sin(aside / 23.0) * 3.0 + sin(aside / 170.0 + shore) * minf(absf(aside), 40.0)
	if kind == Kind.SEA:
		return ahead - bays
	var middle := Vector2(ahead / (LAKE_LENGTH * 0.5) - 1.0, aside / LAKE_HALF_BREADTH)
	return (1.0 - middle.length()) * LAKE_LENGTH * 0.5 - sin(aside / 23.0) * 3.0


## The ground at [param at], [param height] high without the water, cut down (never raised) to
## hold it.
func carve(height: float, at: Vector2) -> float:
	var bank: float = BANK + BANK_WIDEN * at.length()
	var inside: float = edge(at)
	if inside <= -bank:
		return height
	var depth: float = lerpf(SHALLOW, DEEP, clampf(inside / 30.0, 0.0, 1.0))
	var share: float = (
		smoothstep(-bank, 1.5, inside) * smoothstep(RING_GROUND.x, RING_GROUND.y, at.length())
	)
	return minf(height, lerpf(height, level - depth, share))


## The water as plain values.
func to_array() -> Array:
	return [
		kind,
		snappedf(level, 0.001),
		snappedf(toward, 0.0001),
		shore,
		course.to_array() if course != null else [],
		color.to_html(),
		snappedf(ice, 0.01)
	]
