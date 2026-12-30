class_name DroneSetSpec
extends RefCounted
## The description of a Drone camera set: everything the renderer needs to build the 3D picture
## of a world, as plain data. Built by DroneSetBuilder from the world's facts and nothing else,
## so the same world always gives the same description (tests compare descriptions, not pixels).
## Each layer (DroneSetLayer) fills its own part: sky, ground, the Ring, later weather, photo
## cues, set pieces and ground photos.
## Bible: docs/content/act1-locations.md section 6 (way 1)

## What falls from the sky.
enum Precip { NONE, SNOW, RAIN, DUST }

## Depth of a pond, and the width of its bank (m).
const POND_DEPTH: float = 0.6
const POND_BANK: float = 3.5
## How deep a dry riverbed lies (m).
const BED_DEPTH: float = 1.1

## The world pictured.
var world_id: StringName = &""
## Seed of the set's variation (ConsoleLog.stable_hash of the world id).
var seed_value: int = 0
## The ids of the layers that built this description, in order.
var layer_ids: Array[StringName] = []
## The photo cues the picture must show (PhotoCues), kept so a test can check every one is drawn.
var cues: Array[PhotoCues.Cue] = []

## Sky colour at the top and at the horizon.
var sky_top: Color = Color.BLACK
var sky_horizon: Color = Color.BLACK
## Direction the light travels (from the sun), its colour and strength; strength 0 is no sun.
var sun_direction: Vector3 = Vector3(-0.4, -0.7, -0.5)
var sun_color: Color = Color.WHITE
var sun_energy: float = 0.0
## Ambient light colour and strength.
var ambient_color: Color = Color.WHITE
var ambient_energy: float = 0.4
## Fog colour and density (0 is clear).
var fog_color: Color = Color.GRAY
var fog_density: float = 0.0
## A giant planet in the sky (a moon's view): size as a fraction of the view, 0 for none.
var sky_body_size: float = 0.0
var sky_body_color: Color = Color.WHITE
## Where the giant planet hangs: turn from the view direction and height over the horizon (rad).
var sky_body_yaw: float = 0.6
var sky_body_height: float = 0.35
## What falls, and how hard (0 to 1).
var precip: Precip = Precip.NONE
var precip_amount: float = 0.0
## Cloud deck: cover (0 clear to 1 solid) and colour.
var cloud_cover: float = 0.0
var cloud_color: Color = Color.WHITE
## Heat shimmer strength (0 none, 1 full).
var shimmer: float = 0.0

## Ground colour, and the ground's side length in metres.
var ground_color: Color = Color.GRAY
## The colour of peaks, dune crests, marsh pools and ice cracks (see DroneTerrainRules).
var ground_accent: Color = Color.GRAY
## The ground's texture, and that of its peaks and steep slopes (DroneGroundSurfaces).
var ground_surface: StringName = DroneGroundSurfaces.GRAVEL
var top_surface: StringName = DroneGroundSurfaces.ROCK
## The ground's shape (WorldDef.Terrain).
var terrain: int = WorldDef.Terrain.FLAT
var ground_size: float = 120.0
## Relief: tallest hump in metres, and the horizontal size of one hump.
var relief_height: float = 0.0
var relief_scale: float = 30.0
## Ground cells per side (the mesh resolution).
var ground_cells: int = 40
## Offsets that give each world its own relief.
var relief_offset: Vector2 = Vector2.ZERO

## Where the Ring stands (on the ground), its outer radius and the way it faces.
var ring_position: Vector3 = Vector3.ZERO
var ring_radius: float = 2.6
var ring_yaw: float = 0.0
## True when the wormhole is open in it (every picture the Drone takes), its lamps lit.
var ring_open: bool = false
## Everything else placed in the set, in layer order.
var props: Array[DronePropSpec] = []
## The props of the land around the set (DroneOutlandLayer), only for the picture.
var outland: Array[DronePropSpec] = []

## The Drone's eye: where it hovers and the point it looks at.
var camera_position: Vector3 = Vector3(0, 3, 12)
var camera_target: Vector3 = Vector3(0, 2, 0)
var camera_fov: float = 60.0
## The sea, lake or river (DroneWaterLayer); null for none.
var water: DroneWaterBody = null
## Ponds cut into the ground: x, surface height, z, radius.
var ponds: Array[Vector4] = []
## How speckled radiation makes the Drone's picture (0 clean, 1 heavily).
var specks: float = 0.0
## The road, track, dry riverbed or trail leading away (DronePathLayer) and which it is; null
## and empty for none.
var path: DroneCourse = null
var path_look: StringName = &""
## What moves far off (DroneMotionLayer), the wind that carries it (m/s along x and z), and how
## dark the shadows of passing clouds are (0 none).
var movers: Array[DroneMoverSpec] = []
var wind: Vector2 = Vector2.ZERO
var cloud_shadow: float = 0.0
## The far distance past the set's edge (DroneHorizonLayer); null when no layer wrote it.
var horizon: DroneHorizonSpec = null


## Height of the ground at ([param x], [param z]): the land's own height, cut down where water or
## a dry riverbed lies.
func ground_height(x: float, z: float) -> float:
	return carved(natural_height(x, z), Vector2(x, z))


## [param height], the land's own at [param at], cut down where water or a dry riverbed lies.
func carved(height: float, at: Vector2) -> float:
	for pond: Vector4 in ponds:
		var bank: float = at.distance_to(Vector2(pond.x, pond.z)) - pond.w
		if bank < POND_BANK:
			var share: float = 1.0 - smoothstep(-1.0, POND_BANK, bank)
			return minf(height, lerpf(height, pond.y - POND_DEPTH, share))
	if water != null:
		return water.carve(height, at)
	if path_look == DronePathLayer.BED:
		return height - BED_DEPTH * smoothstep(-2.5, 2.0, path.edge(at))
	return height


## Height of the land at ([param x], [param z]) before water: value noise from the set's
## offsets, held flat around the Ring so it stands on level ground.
func natural_height(x: float, z: float) -> float:
	if relief_height <= 0.0:
		return 0.0
	var at := Vector2(x, z) / relief_scale + relief_offset
	var raw: float = (
		DroneHorizonRules.noise(at, seed_value) * 0.7
		+ DroneHorizonRules.noise(at * 2.3, seed_value) * 0.3
	)
	raw = DroneTerrainRules.shape(raw, at, terrain)
	# Among mountains the level ground reaches the Drone's eye, so it sees cliffs, not its feet.
	var is_steep: bool = terrain == WorldDef.Terrain.MOUNTAINOUS
	var flat_from: float = ring_radius * (4.5 if is_steep else 2.0)
	var distance: float = Vector2(x - ring_position.x, z - ring_position.z).length()
	var blend: float = smoothstep(flat_from, flat_from * 3.0, distance)
	return raw * relief_height * blend


## The description as plain values, in a fixed order: two sets are the same when these are equal.
func to_array() -> Array:
	var prop_values: Array = []
	for prop: DronePropSpec in props:
		prop_values.append(prop.to_array())
	var outland_values: Array = []
	for prop: DronePropSpec in outland:
		outland_values.append(prop.to_array())
	var mover_values: Array = []
	for mover: DroneMoverSpec in movers:
		mover_values.append(mover.to_array())
	return [
		world_id,
		seed_value,
		layer_ids,
		cues,
		[sky_top.to_html(), sky_horizon.to_html(), sky_body_size, sky_body_color.to_html()],
		[snappedf(sky_body_yaw, 0.001), snappedf(sky_body_height, 0.001)],
		[
			precip,
			snappedf(precip_amount, 0.001),
			snappedf(cloud_cover, 0.001),
			cloud_color.to_html()
		],
		snappedf(shimmer, 0.001),
		[snappedf(sun_energy, 0.001), sun_color.to_html(), sun_direction.snappedf(0.001)],
		[ambient_color.to_html(), snappedf(ambient_energy, 0.001)],
		[fog_color.to_html(), snappedf(fog_density, 0.00001)],
		[
			ground_color.to_html(),
			ground_accent.to_html(),
			ground_surface,
			top_surface,
			terrain,
			ground_size,
			relief_height,
			relief_scale,
			ground_cells
		],
		[relief_offset.snappedf(0.001), ring_position.snappedf(0.001), ring_radius, ring_yaw],
		ring_open,
		[camera_position.snappedf(0.001), camera_target.snappedf(0.001), camera_fov],
		prop_values,
		outland_values,
		water.to_array() if water != null else [],
		[ponds, snappedf(specks, 0.001)],
		[path_look, path.to_array() if path != null else []],
		[mover_values, wind.snappedf(0.001), cloud_shadow],
		horizon.to_array() if horizon != null else [],
	]
