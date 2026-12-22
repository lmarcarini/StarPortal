class_name DroneHorizonSpec
extends RefCounted
## The far distance of a Drone set, as plain data (owner, 2026-12-17): the ground carried on past
## the set's edge to the last ridge, two or three ridge lines rising out of it whose tops follow
## the world's terrain (DroneFarGround), and at most one far landmark on them. The set
## itself is only a 120 m square; this makes every world look like it goes on. Written by
## DroneHorizonLayer, drawn by DroneHorizonMesh.
## Bible: docs/content/act1-locations.md section 6 (way 1, the horizon)


## One ridge line: a ring of [member heights] tops (evenly spaced around the set, starting at
## +x and turning towards +z) at [member radius] metres, coloured [member top]
## at its tallest.
class Band:
	extends RefCounted
	var radius: float = 400.0
	var heights: PackedFloat32Array = PackedFloat32Array()
	## The most a top may rise (m).
	var tallest: float = 1.0
	var top: Color = Color.GRAY
	## Humps around the set (the ridge's spurs follow them).
	var humps: float = 10.0
	## Varies the lumps on the ridge's sides.
	var crag_seed: int = 0
	## True for a mesa's steep side.
	var is_cliff: bool = false

	## The top at [param angle] around the set, between the two nearest samples.
	func height_at(angle: float) -> float:
		var at: float = fposmod(angle / TAU, 1.0) * heights.size()
		var first: int = int(at) % heights.size()
		return lerpf(heights[first], heights[(first + 1) % heights.size()], at - floorf(at))

	## The band as plain values.
	func to_array() -> Array:
		var rounded: Array = []
		for height: float in heights:
			rounded.append(snappedf(height, 0.01))
		return [radius, top.to_html(), humps, crag_seed, is_cliff, rounded]


## One far landmark: what it is ([constant DroneHorizonRules.VOLCANO] and the others), the
## direction it stands in (yaw from +x, turning towards +z), how far and how tall, and its
## colour.
class Landmark:
	extends RefCounted
	var kind: StringName = &""
	var yaw: float = 0.0
	var distance: float = 600.0
	var height: float = 60.0
	var color: Color = Color.GRAY
	var haze: float = 0.0

	## The landmark as plain values.
	func to_array() -> Array:
		return [
			kind,
			snappedf(yaw, 0.001),
			distance,
			snappedf(height, 0.01),
			color.to_html(),
			snappedf(haze, 0.001)
		]


## Where the first ridge stands (the first band's radius), and how far the ground's own relief
## carries on before it settles.
var skirt_radius: float = 400.0
var relief_reach: float = 160.0
## Where the far ground ends.
var far_radius: float = 1800.0
## The ridge lines, nearest first.
var bands: Array[Band] = []
## The far landmark; null for none.
var landmark: Landmark = null


## The description as plain values, in a fixed order.
func to_array() -> Array:
	var band_values: Array = []
	for band: Band in bands:
		band_values.append(band.to_array())
	return [
		skirt_radius,
		relief_reach,
		far_radius,
		band_values,
		landmark.to_array() if landmark != null else [],
	]
