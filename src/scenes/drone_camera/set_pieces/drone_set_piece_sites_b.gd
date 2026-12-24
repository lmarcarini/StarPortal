class_name DroneSetPieceSitesB
extends RefCounted
## Where the hand-placed set pieces of SHRINE, CROWN, THRESHOLD, CENOTAPH and DISTAFF stand. Pure:
## each function adds props to a DroneSetSpec from the generator it is given. The meshes are built
## by DroneSetPieceMeshesB.
## Bible: docs/content/act1-locations.md section 6 (way 2, authored set pieces)

const _FIGURE: Color = Color("#8c877d")
const _LAWN: Color = Color("#4c8a3c")
const _HEDGE: Color = Color("#2f6a30")
const _LIGHT: Color = Color("#bfe9ff")
const _MARKER: Color = Color("#5f5c56")
const _BURNT: Color = Color("#6b5f54")
const _FLOWERS: Array[Color] = [Color("#f2efe6"), Color("#e8c93c"), Color("#9a6fd0")]


## SHRINE: figures with no mouths round the hilltop, flowers at their feet.
static func shrine_figures(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var toward: float = DroneScatter.toward_camera(spec)
	var angles: Array[float] = [-1.5, -1.0, -0.62, 0.62, 1.0, 1.5, 2.7, 3.55, 4.4]
	for index: int in angles.size():
		var angle: float = toward + angles[index]
		var distance: float = rng.randf_range(5.2, 7.5) + (2.0 if index >= 6 else 0.0)
		var at: Vector3 = DroneScatter.around_ring(spec, angle, distance)
		var height: float = rng.randf_range(2.3, 3.0)
		var yaw: float = angle + PI + rng.randf_range(-0.25, 0.25)
		DroneSetPieceSites.add(spec, &"shrine_figure", at, Vector3(0.95, height, 0.7), _FIGURE, yaw)
		var feet: Vector3 = at + Vector3(sin(yaw), 0, cos(yaw)) * 0.9
		var flower: Color = _FLOWERS[rng.randi_range(0, _FLOWERS.size() - 1)]
		DroneSetPieceSites.add(spec, &"flowers", feet, Vector3(0.9, 0.25, 0.9), flower, yaw)


## CROWN: a dome like still water over lawns, beds and hedges, with the Ring in the middle.
static func crown_dome(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var radius: float = 17.0
	var centre := Vector3(spec.ring_position.x, 0.0, spec.ring_position.z)
	var water := Color(0.55, 0.78, 0.86)
	DroneSetPieceSites.add(
		spec, &"garden_dome", centre, Vector3(radius * 2.0, radius * 0.62, radius * 2.0), water
	)
	DroneSetPieceSites.add(
		spec, &"lawn", centre + Vector3(0, 0.03, 0), Vector3(radius * 1.9, 0.1, radius * 1.9), _LAWN
	)
	var toward: float = DroneScatter.toward_camera(spec)
	for row: int in 3:
		for side: float in [-1.0, 1.0]:
			var angle: float = toward + side * (0.85 + row * 0.38)
			var at: Vector3 = DroneScatter.around_ring(spec, angle, 6.5 + row * 3.0)
			var tint: Color = _HEDGE.lerp(Color("#d96a3a"), rng.randf_range(0.0, 0.35))
			DroneSetPieceSites.add(
				spec, &"garden_bed", at, Vector3(6.0, 0.7, 1.4), tint, angle + PI / 2.0
			)
	for index: int in 5:
		var angle: float = toward + PI + (index - 2) * 0.5
		var at: Vector3 = DroneScatter.around_ring(spec, angle, rng.randf_range(8.0, 12.0))
		var size := Vector3(1.8, rng.randf_range(2.4, 3.2), 1.8)
		DroneSetPieceSites.add(spec, &"hedge", at, size, _HEDGE.lightened(0.05), angle)


## THRESHOLD: lights moving in the dark water in repeating patterns (the same trios and rings
## at growing distances), kelp, and silt ridges.
static func threshold_deep(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var toward: float = DroneScatter.toward_camera(spec)
	for group: int in 3:
		var distance: float = 7.0 + group * 3.5
		var base: float = toward + (0.65 + group * 0.6) * (1.0 if group % 2 == 0 else -1.0)
		for index: int in 3:
			var at: Vector3 = DroneScatter.around_ring(spec, base + (index - 1) * 0.28, distance)
			at.y = 1.2 + index * 0.8 + group * 0.5
			DroneSetPieceSites.add(
				spec, &"deep_light", at, Vector3.ONE * (0.32 - group * 0.05), _LIGHT
			)
	for index: int in 8:
		var angle: float = toward + PI + (index - 3.5) * 0.45
		var at: Vector3 = DroneScatter.around_ring(spec, angle, 8.0 + (index % 3) * 2.5)
		DroneSetPieceSites.add(spec, &"light_ring", at + Vector3(0, 2.2, 0), Vector3.ONE, _LIGHT)
	for _index: int in 16:
		var at: Vector3 = DroneScatter.in_view(spec, rng, 6.0, 22.0, 3.5)
		var size := Vector3(0.5, rng.randf_range(2.0, 4.5), 0.5)
		DroneSetPieceSites.add(spec, &"kelp", at, size, Color("#1f4d3a"), rng.randf() * TAU)
	for _index: int in 5:
		var at: Vector3 = DroneScatter.in_view(spec, rng, 10.0, 26.0, 6.0)
		var ridge := Vector3(rng.randf_range(5.0, 9.0), 0.9, 3.0)
		DroneSetPieceSites.add(
			spec, &"mound", at, ridge, spec.ground_color.darkened(0.1), rng.randf() * PI
		)


## CENOTAPH: thousands of markers in rings round a mound of stone, the buried Ring at its heart.
static func cenotaph_markers(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var toward: float = DroneScatter.toward_camera(spec)
	var at := Vector3(spec.ring_position.x, 0.0, spec.ring_position.z)
	var heap_at: Vector3 = at + Vector3(sin(toward + PI), 0, cos(toward + PI)) * 5.0
	DroneSetPieceSites.add(
		spec, &"stone_heap", heap_at, Vector3(10.0, 3.0, 6.0), _MARKER.darkened(0.12), toward
	)
	var radius: float = 7.5
	while radius < 34.0:
		var ring_at: Vector3 = at
		ring_at.y = spec.ground_height(at.x + radius, at.z)
		DroneSetPieceSites.add(
			spec,
			&"marker_ring",
			ring_at,
			Vector3(radius, rng.randf_range(1.0, 1.5), 1.0),
			_MARKER,
			toward
		)
		radius += 1.7


## DISTAFF: a street of roofless, burned houses on both sides of the Ring, and more streets of
## them behind it, up to the edge of the view.
static func burned_city(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var facing: float = DroneScatter.toward_camera(spec)
	var ring: float = DroneScatter.ring_ahead(spec)
	for block: int in 5:
		for column: int in range(-4, 5):
			if column == 0 or (block == 0 and absi(column) == 1):
				continue
			var lateral: float = column * 6.4 - signf(column) * 1.2 + rng.randf_range(-0.4, 0.4)
			var ahead: float = ring + block * 7.5 + rng.randf_range(-0.6, 0.6)
			var size := Vector3(
				rng.randf_range(4.2, 5.4), rng.randf_range(2.2, 3.6), rng.randf_range(4.0, 5.2)
			)
			var tint: Color = _BURNT.darkened(rng.randf_range(0.0, 0.3))
			var at: Vector3 = DroneScatter.at(spec, ahead, lateral)
			if DroneScatter.is_clear(spec, at, 4.5):
				DroneSetPieceSites.add(spec, &"burned_house", at, size, tint, facing)
