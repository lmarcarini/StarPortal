class_name DroneHorizonLayer
extends DroneSetLayer
## The far distance (owner, 2026-12-17): the ground carried on to the first ridge, the ridge
## lines of the world's terrain (DroneHorizonRules) faded into the horizon colour by the air,
## a tree line on a forest world, and the world's far landmark, turned to stand in the photo
## beside the Ring. Runs after the sky, ground and Ring, whose colours and eye it reads.
## Bible: docs/content/act1-locations.md section 6 (way 1, the horizon)

## How far beside the Ring (radians, either side) the landmark stands in the photo.
const LANDMARK_TURN: Vector2 = Vector2(0.22, 0.5)
## The most a landmark fades: it is the one thing in the distance the photo is meant to show.
const LANDMARK_HAZE: float = 0.5


func layer_id() -> StringName:
	return &"horizon"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var horizon := DroneHorizonSpec.new()
	horizon.haze_color = spec.sky_horizon.lerp(spec.fog_color, 0.5)
	horizon.haze = clampf(
		DroneHorizonRules.HAZE[facts.atmosphere] + spec.fog_density * 12.0,
		0.0,
		DroneHorizonRules.MAX_HAZE
	)
	var rows: Array = DroneHorizonRules.bands_of(facts.terrain, rng.randf())
	var last: Array = rows[rows.size() - 1]
	var farthest: float = last[0]
	var trees: float = _tree_height(facts)
	for index: int in rows.size():
		var row: Array = rows[index]
		var band := DroneHorizonSpec.Band.new()
		band.radius = row[0]
		var seed_value: int = rng.randi()
		var shape_index: int = row[3]
		var humps: float = row[2]
		var tallest: float = row[1]
		band.heights = DroneHorizonRules.profile(
			shape_index as DroneHorizonRules.Shape, humps, tallest, seed_value
		)
		if index < 2 and trees > 0.0:
			_add_trees(band, trees * (1.0 - index * 0.4), seed_value)
		_colour(band, facts, spec, DroneHorizonRules.haze_at(band.radius, farthest, horizon.haze))
		horizon.bands.append(band)
	horizon.skirt_radius = horizon.bands[0].radius
	horizon.landmark = _landmark(facts, rng, spec, horizon)
	spec.horizon = horizon


func _tree_height(facts: WorldFacts) -> float:
	if facts.terrain == WorldDef.Terrain.ICE or facts.climate == WorldDef.Climate.FROZEN:
		return 0.0
	if facts.biome != WorldDef.Biome.FOREST and facts.terrain != WorldDef.Terrain.MARSH:
		return 0.0
	return DroneHorizonRules.TREE_LINE[facts.plants]


func _add_trees(band: DroneHorizonSpec.Band, tall: float, seed_value: int) -> void:
	for index: int in band.heights.size():
		var angle: float = TAU * index / band.heights.size()
		band.heights[index] += DroneHorizonRules.tree_line(angle, tall, seed_value)


func _colour(
	band: DroneHorizonSpec.Band, facts: WorldFacts, spec: DroneSetSpec, haze: float
) -> void:
	var foot: Color = spec.ground_color.darkened(0.08)
	var top: Color = spec.ground_color.lerp(spec.ground_accent, 0.6)
	match facts.terrain:
		WorldDef.Terrain.MOUNTAINOUS:
			top = spec.ground_accent.lerp(Color(0.55, 0.53, 0.5), 0.35)
		WorldDef.Terrain.ICE:
			top = spec.ground_color.lightened(0.15)
		WorldDef.Terrain.MARSH:
			top = spec.ground_color.darkened(0.35)
	if facts.climate == WorldDef.Climate.FROZEN and band.radius >= 1000.0:
		top = Color(0.9, 0.92, 0.95)
	band.foot = foot
	band.top = top
	band.haze = haze


func _landmark(
	facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec, horizon: DroneHorizonSpec
) -> DroneHorizonSpec.Landmark:
	var kind: StringName = DroneHorizonRules.landmark_of(facts)
	if kind.is_empty():
		return null
	var mark := DroneHorizonSpec.Landmark.new()
	mark.kind = kind
	mark.height = DroneHorizonRules.landmark_height(kind) * rng.randf_range(0.85, 1.15)
	var look: Vector3 = spec.camera_target - spec.camera_position
	var turn: float = rng.randf_range(LANDMARK_TURN.x, LANDMARK_TURN.y)
	mark.yaw = atan2(look.z, look.x) + (turn if rng.randf() < 0.5 else -turn)
	var behind: int = mini(1, horizon.bands.size() - 1)
	mark.distance = horizon.bands[0].radius * 1.35
	if kind == DroneHorizonRules.VOLCANO:
		mark.distance = horizon.bands[behind].radius * 0.95
	var haze: float = DroneHorizonRules.haze_at(
		mark.distance, horizon.bands[horizon.bands.size() - 1].radius, horizon.haze
	)
	mark.color = horizon.bands[behind].foot.lerp(horizon.bands[behind].top, 0.5).darkened(0.2)
	mark.haze = minf(haze, LANDMARK_HAZE)
	return mark
