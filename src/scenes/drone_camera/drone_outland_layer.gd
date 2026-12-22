class_name DroneOutlandLayer
extends DroneSetLayer
## The land around the set (owner, 2026-12-21): the same trees, fungus, scrub, boulders and ruins
## the set shows near the Ring, carried on all round it and out over the first ridge, so the set
## does not stop where its own props do. Only kinds the set's cues already show, so the picture
## tells the player nothing new. They go to DroneSetSpec.outland, apart from the set's own props:
## the cameras, the cues and the thermal camera's hidden bodies do not count them. Runs last.
## Bible: docs/content/act1-locations.md section 6 (way 1, props)

## Nearest an outland prop stands to the Ring (the teams' ground photos are taken inside this).
const NEAR: float = 32.0
## Trees or fungus of a dense stand, scrub, and boulders (few where plants grow), and how far
## out each goes (m).
const STAND_COUNT: int = 1600
const STAND_FAR: float = 430.0
const SCRUB_COUNT: int = 300
const SCRUB_FAR: float = 200.0
const ROCK_COUNT: int = 340
const FEW_ROCKS: int = 90
const ROCK_FAR: float = 420.0
## Groups of ruins, the pieces in each, and how far out they go.
const RUIN_GROUPS: int = 6
const RUIN_PIECES: int = 7
const RUIN_FAR: float = 230.0
## Stands have clearings this wide (m) where the noise is under this level.
const CLEARING: float = 38.0
const CLEARING_LEVEL: float = 0.36
## Shades of leaf the outland takes from the set's plants (each is drawn apart).
const SHADES: int = 2
## Above 0.5 puts more of the props near the set (0.5 would spread them evenly).
const CROWD: float = 1.15
const TRIES: int = 6
## Kinds of water no prop stands in.
const _WATER: Array[StringName] = [&"pond", &"lake", &"sea", &"river"]
const _RUIN_MODELS: Array[StringName] = [
	&"Wall_UnevenBrick_Straight",
	&"Wall_Arch",
	&"Corner_Exterior_Brick",
	&"Wall_UnevenBrick_Window_Wide_Round"
]

## The water of the set being written.
var _water: Array[DronePropSpec] = []


func layer_id() -> StringName:
	return &"outland"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	_water = _of_kinds(spec, _WATER)
	if spec.cues.has(PhotoCues.Cue.DENSE_PLANTS):
		_stand(rng, spec)
	if facts.plants != WorldDef.Plants.NONE:
		_scrub(rng, spec)
	_rocks(rng, spec, ROCK_COUNT if spec.cues.has(PhotoCues.Cue.BARE_GROUND) else FEW_ROCKS)
	if spec.cues.has(PhotoCues.Cue.RUINS):
		_ruins(facts, rng, spec)


## More of the set's own trees or fungus: the same models and colours.
func _stand(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var near: Array[DronePropSpec] = _of_kinds(spec, [&"tree", &"fungus"])
	if near.is_empty():
		return
	for _index: int in STAND_COUNT:
		var at: Vector3 = _place(rng, spec, STAND_FAR)
		if at == Vector3.INF or _is_clearing(spec, at):
			continue
		var like: DronePropSpec = near[rng.randi_range(0, near.size() - 1)]
		var leaf: Color = near[rng.randi_range(0, mini(SHADES, near.size()) - 1)].color
		var prop := DronePropSpec.create(like.kind, at, like.size, leaf)
		spec.outland.append(prop.with_model(like.model).with_yaw(rng.randf_range(0.0, TAU)))


func _scrub(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var near: Array[DronePropSpec] = _of_kinds(spec, [&"shrub", &"tuft"])
	if near.is_empty():
		return
	for _index: int in SCRUB_COUNT:
		var at: Vector3 = _place(rng, spec, SCRUB_FAR)
		if at == Vector3.INF:
			continue
		var like: DronePropSpec = near[rng.randi_range(0, near.size() - 1)]
		var size: Vector3 = like.size * rng.randf_range(0.8, 1.6)
		var leaf: Color = near[rng.randi_range(0, mini(SHADES, near.size()) - 1)].color
		var prop := DronePropSpec.create(like.kind, at, size, leaf)
		spec.outland.append(prop.with_yaw(rng.randf_range(0.0, TAU)))


## Boulders, larger further out so they still show there.
func _rocks(rng: RandomNumberGenerator, spec: DroneSetSpec, count: int) -> void:
	var base: Color = spec.ground_color.lerp(Color(0.45, 0.43, 0.41), 0.55).darkened(0.1)
	for index: int in count:
		var at: Vector3 = _place(rng, spec, ROCK_FAR)
		if at == Vector3.INF:
			continue
		var away: float = clampf(Vector2(at.x, at.z).length() / ROCK_FAR, 0.0, 1.0)
		var wide: float = rng.randf_range(0.8, 2.6) * (1.0 + away * 3.5)
		var size := Vector3(wide, wide * rng.randf_range(0.5, 0.95), wide * 0.8)
		var prop := DronePropSpec.create(&"rock", at, size, base.darkened(0.08 * (index % 3)))
		spec.outland.append(prop.with_yaw(rng.randf_range(0.0, TAU)))


## Broken walls in groups, or cut blocks where the stone is only worked.
func _ruins(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var walls: bool = (
		facts.structures == WorldDef.Structures.RUINS
		or facts.location_type == WorldDef.LocationType.RUINS
	)
	for _group: int in RUIN_GROUPS:
		var middle: Vector3 = _place(rng, spec, RUIN_FAR)
		if middle == Vector3.INF:
			continue
		var square: float = rng.randf_range(0.0, TAU)
		for _piece: int in RUIN_PIECES:
			var offset := Vector3(rng.randf_range(-9.0, 9.0), 0, rng.randf_range(-9.0, 9.0))
			var at: Vector3 = _on_ground(spec, middle + offset)
			if Vector2(at.x, at.z).length() >= NEAR and _is_dry(at):
				var turn: float = square + rng.randi_range(0, 3) * PI / 2.0
				spec.outland.append(_ruin(rng, spec, at, walls).with_yaw(turn))


static func _ruin(
	rng: RandomNumberGenerator, spec: DroneSetSpec, at: Vector3, wall: bool
) -> DronePropSpec:
	var stone: Color = spec.ground_color.lerp(Color(0.55, 0.53, 0.5), 0.6).darkened(0.1)
	if wall:
		var size: Vector3 = Vector3.ONE * rng.randf_range(3.0, 5.5)
		var model: StringName = _RUIN_MODELS[rng.randi_range(0, _RUIN_MODELS.size() - 1)]
		return DronePropSpec.create(&"ruin_wall", at, size, stone).with_model(model)
	var tall: float = rng.randf_range(0.8, 1.8)
	return DronePropSpec.create(&"stone_block", at, Vector3(tall * 1.6, tall, tall), stone)


static func _of_kinds(spec: DroneSetSpec, kinds: Array[StringName]) -> Array[DronePropSpec]:
	var found: Array[DronePropSpec] = []
	for prop: DronePropSpec in spec.props:
		if kinds.has(prop.kind):
			found.append(prop)
	return found


## A dry place on the ground, NEAR to [param far] metres from the Ring; Vector3.INF for none.
func _place(rng: RandomNumberGenerator, spec: DroneSetSpec, far: float) -> Vector3:
	for _try: int in TRIES:
		var away: float = lerpf(NEAR, far, pow(rng.randf(), CROWD))
		var angle: float = rng.randf_range(0.0, TAU)
		var at := Vector3(cos(angle) * away, 0.0, sin(angle) * away)
		if _is_dry(at):
			return _on_ground(spec, at)
	return Vector3.INF


## True when [param at] is outside every piece of water.
func _is_dry(at: Vector3) -> bool:
	for prop: DronePropSpec in _water:
		var local: Vector3 = (at - prop.position).rotated(Vector3.UP, -prop.yaw)
		if absf(local.x) < prop.size.x * 0.5 + 1.0 and absf(local.z) < prop.size.z * 0.5 + 1.0:
			return false
	return true


static func _on_ground(spec: DroneSetSpec, at: Vector3) -> Vector3:
	return Vector3(at.x, DroneFarGround.height(spec, at.x, at.z), at.z)


static func _is_clearing(spec: DroneSetSpec, at: Vector3) -> bool:
	var level: float = DroneHorizonRules.noise(Vector2(at.x, at.z) / CLEARING, spec.seed_value + 5)
	return level < CLEARING_LEVEL
