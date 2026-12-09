class_name DroneSetPieceSites
extends RefCounted
## Where the hand-placed set pieces of SILL, MILESTONE, GLASSFIELD, BELLWORKS and LANTERN stand.
## Pure: each function adds props to a DroneSetSpec from the generator it is given. The meshes
## are built by DroneSetPieceMeshes.
## Bible: docs/content/act1-locations.md section 6 (way 2, authored set pieces)

## The height of LANTERN's platform deck above the ground.
const PLATFORM_HEIGHT: float = 6.0
const _STONE: Color = Color("#7d7a74")
const _BRONZE: Color = Color("#a8743a")
const _GLASS: Color = Color("#2f7f76")
const _BELL: Color = Color("#6a4818")
const _WOOD: Color = Color("#5b4630")


## Adds a prop of [param kind] and returns it.
static func add(
	spec: DroneSetSpec,
	kind: StringName,
	at: Vector3,
	size: Vector3,
	colour: Color,
	yaw: float = 0.0
) -> DronePropSpec:
	var prop: DronePropSpec = DronePropSpec.create(kind, at, size, colour).with_yaw(yaw)
	spec.props.append(prop)
	return prop


## SILL: a tall carved slab at the Ring's foot, worn smooth, to one side of the view.
static func sill_slab(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var toward: float = DroneScatter.toward_camera(spec)
	var side: float = 1.0 if rng.randf() < 0.5 else -1.0
	var at: Vector3 = DroneScatter.around_ring(spec, toward + side * 0.95, 5.2)
	var slab: Vector3 = Vector3(2.0, 2.5, 0.45)
	add(spec, &"sill_slab", at, slab, _STONE, toward - side * 0.5)
	for chip: int in 4:
		var near: Vector3 = DroneScatter.around_ring(
			spec, toward + side * (0.5 + chip * 0.12), 5.6 + rng.randf() * 1.4
		)
		var size: float = rng.randf_range(0.3, 0.6)
		add(spec, &"stone_block", near, Vector3(size, size * 0.6, size), _STONE.darkened(0.1))


## MILESTONE: rows of bronze pegs run out from the Ring in every direction; the last row stops
## halfway.
static func milestone_pegs(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var rows: int = 14
	var toward: float = DroneScatter.toward_camera(spec)
	for row: int in rows:
		var angle: float = toward + TAU * (row + 0.5) / rows
		var count: int = 4 if row == rows - 1 else 9
		for index: int in count:
			var at: Vector3 = DroneScatter.around_ring(spec, angle, 6.0 + index * 3.6)
			var jitter: float = rng.randf_range(-0.15, 0.15)
			if absf(at.x) > DroneScatter.EDGE or absf(at.z) > DroneScatter.EDGE:
				break
			add(spec, &"bronze_peg", at, Vector3(0.14, 0.9, 0.14), _BRONZE, angle + jitter)


## GLASSFIELD: the ground fused to glass in a circle centred on the Ring.
static func glass_ring(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var radius: float = 30.0
	var at := Vector3(spec.ring_position.x, 0.04, spec.ring_position.z)
	add(
		spec, &"glass_ring", at, Vector3(radius * 2.0, 0.1, radius * 2.0), _GLASS, rng.randf() * TAU
	)
	for index: int in 9:
		var angle: float = rng.randf_range(0.0, TAU)
		var spot: Vector3 = DroneScatter.around_ring(spec, angle, rng.randf_range(7.0, 24.0))
		if DroneScatter.is_clear(spec, spot, 4.0):
			var size: Vector3 = Vector3(rng.randf_range(0.5, 1.1), rng.randf_range(0.7, 1.6), 0.5)
			add(spec, &"glass_shard", spot, size, _GLASS.lightened(0.15), rng.randf() * TAU)


## BELLWORKS: broken bronze bells lie round the Ring and doorways bricked up from the outside.
static func bellworks_bells(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var placed: int = 0
	for _try: int in 60:
		if placed >= 18:
			break
		var angle: float = rng.randf_range(0.0, TAU)
		var at: Vector3 = DroneScatter.around_ring(spec, angle, rng.randf_range(4.2, 24.0))
		if not DroneScatter.is_clear(spec, at, 3.6):
			continue
		var size: float = rng.randf_range(1.1, 2.0)
		add(spec, &"broken_bell", at, Vector3(size, size * 1.05, size), _BELL, rng.randf() * TAU)
		placed += 1
	var toward: float = DroneScatter.toward_camera(spec)
	for index: int in 2:
		var side: float = -1.0 if index == 0 else 1.0
		var door: Vector3 = DroneScatter.around_ring(spec, toward + side * 1.9, 9.0)
		add(spec, &"bricked_door", door, Vector3(2.4, 2.6, 0.5), _STONE, toward + side * 0.2)


## LANTERN: the Ring on a wooden platform high in the trees, a lamp in its niche. Lifts the Ring
## and the Drone with it.
static func lantern_platform(spec: DroneSetSpec) -> void:
	var ground := Vector3(spec.ring_position.x, spec.ground_height(0, 0), spec.ring_position.z)
	var yaw: float = DroneScatter.toward_camera(spec)
	var size := Vector3(8.0, PLATFORM_HEIGHT, 7.0)
	add(spec, &"lantern_platform", ground, size, _WOOD, yaw)
	spec.ring_position.y = ground.y + PLATFORM_HEIGHT
	spec.camera_position.y = spec.ring_position.y + 1.8
	spec.camera_target = spec.ring_position + Vector3(0, spec.ring_radius * 0.9, 0)
