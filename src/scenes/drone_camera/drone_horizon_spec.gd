class_name DroneHorizonSpec
extends RefCounted
## The far distance of a Drone set, as plain data (owner, 2026-12-17): the ground carried on past
## the set's edge out to the first ridge (the skirt), two or three ridge lines further out whose
## tops follow the world's terrain, and at most one far landmark on them. The set itself is only
## a 120 m square; this makes every world look like it goes on. Written by DroneHorizonLayer,
## drawn by DroneHorizonMesh.
## Bible: docs/content/act1-locations.md section 6 (way 1, the horizon)


## One ridge line: a ring of [member heights] tops (evenly spaced around the set, starting at
## +x and turning towards +z) at [member radius] metres, coloured from [member foot] up to
## [member top] and faded into the horizon colour by [member haze].
class Band:
	extends RefCounted
	var radius: float = 400.0
	var heights: PackedFloat32Array = PackedFloat32Array()
	var foot: Color = Color.GRAY
	var top: Color = Color.GRAY
	## How much the band fades into the horizon colour (0 to DroneHorizonRules.MAX_HAZE).
	var haze: float = 0.0

	## The band as plain values.
	func to_array() -> Array:
		var rounded: Array = []
		for height: float in heights:
			rounded.append(snappedf(height, 0.01))
		return [radius, foot.to_html(), top.to_html(), snappedf(haze, 0.001), rounded]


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


## Where the skirt ends (the first band's radius), and how far the ground's own relief carries
## on before it settles.
var skirt_radius: float = 400.0
var relief_reach: float = 160.0
## How much the far ground and ridges fade into the horizon colour at the farthest band (0 to 1;
## 0 on an airless world).
var haze: float = 0.0
## The colour they fade into.
var haze_color: Color = Color.GRAY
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
		snappedf(haze, 0.001),
		haze_color.to_html(),
		band_values,
		landmark.to_array() if landmark != null else [],
	]
