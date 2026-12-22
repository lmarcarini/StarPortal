class_name DroneHorizonLayer
extends DroneSetLayer
## The far distance (owner, 2026-12-17): the ground carried on past the set, the ridge lines
## of the world's terrain (DroneHorizonRules) rising out of it, a ragged tree line on a forest
## world's second ridge (the first wears DroneOutlandLayer's trees), and the world's far
## landmark, turned to stand in the photo beside the Ring. Runs after the sky,
## ground and Ring, whose colours and eye it reads.
## Bible: docs/content/act1-locations.md section 6 (way 1, the horizon)

## How far beside the Ring (radians, either side) the landmark stands in the photo.
const LANDMARK_TURN: Vector2 = Vector2(0.22, 0.5)
## The most a landmark fades: it is the one thing in the distance the photo is meant to show.
const LANDMARK_HAZE: float = 0.65


func layer_id() -> StringName:
	return &"horizon"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var horizon := DroneHorizonSpec.new()
	var trees: float = _tree_height(facts)
	for row: Array in DroneHorizonRules.bands_of(facts.terrain, rng.randf()):
		var band := DroneHorizonSpec.Band.new()
		band.radius = row[0]
		band.humps = row[2]
		var seed_value: int = rng.randi()
		var shape: DroneHorizonRules.Shape = row[3]
		band.tallest = row[1]
		band.crag_seed = seed_value + 23
		band.is_cliff = shape == DroneHorizonRules.Shape.MESA
		band.heights = DroneHorizonRules.profile(shape, band.humps, band.tallest, seed_value)
		if horizon.bands.size() == 1 and trees > 0.0:
			_add_trees(band, trees * 0.6, seed_value)
		band.top = _top_colour(band, facts, spec)
		horizon.bands.append(band)
	horizon.skirt_radius = horizon.bands[0].radius
	horizon.far_radius = maxf(
		DroneHorizonRules.LEAST_FAR,
		horizon.bands[horizon.bands.size() - 1].radius * DroneHorizonRules.PAST_LAST
	)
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


func _top_colour(band: DroneHorizonSpec.Band, facts: WorldFacts, spec: DroneSetSpec) -> Color:
	if facts.climate == WorldDef.Climate.FROZEN and band.radius >= 1000.0:
		return Color(0.9, 0.92, 0.95)
	match facts.terrain:
		WorldDef.Terrain.MOUNTAINOUS:
			return spec.ground_accent.lerp(Color(0.55, 0.53, 0.5), 0.35)
		WorldDef.Terrain.ICE:
			return spec.ground_color.lightened(0.15)
		WorldDef.Terrain.MARSH:
			return spec.ground_color.darkened(0.35)
	return spec.ground_color.lerp(spec.ground_accent, 0.6)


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
	mark.color = spec.ground_color.lerp(horizon.bands[behind].top, 0.5).darkened(0.2)
	mark.haze = minf(DroneAirRules.fade_at(spec.fog_density, mark.distance) * 0.85, LANDMARK_HAZE)
	return mark
