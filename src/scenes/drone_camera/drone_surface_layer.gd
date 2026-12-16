class_name DroneSurfaceLayer
extends DroneSetLayer
## What grows and lies on the ground: forest, jungle or fungus where plants are dense, scrub where
## sparse, bare boulders where there are none, and the cracks of dry earth. Cues: dense plants,
## bare ground, cracked earth.
## Bible: docs/content/location-record.md section 4 (photo cues)

## Trees (or fungus) in a dense stand.
const DENSE_COUNT: int = 40
## Shrubs and tufts in sparse scrub.
const SPARSE_COUNT: int = 10
## Bare boulders on ground with no plants.
const ROCK_COUNT: int = 9
## Cracks across dry ground.
const CRACK_COUNT: int = 46


func layer_id() -> StringName:
	return &"surface"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	if spec.cues.has(PhotoCues.Cue.DENSE_PLANTS):
		_stand(facts, rng, spec)
		_scrub(rng, spec, SPARSE_COUNT, _leaf(facts, rng))
	elif facts.plants == WorldDef.Plants.SPARSE:
		_scrub(rng, spec, SPARSE_COUNT, _leaf(facts, rng))
	if spec.cues.has(PhotoCues.Cue.BARE_GROUND):
		_rocks(rng, spec)
	if spec.cues.has(PhotoCues.Cue.CRACKED_EARTH):
		_cracks(rng, spec)


## The colour of leaves (or fungus caps): dark in the cold, bright in the tropics, sickly where
## the climate is toxic.
func _leaf(facts: WorldFacts, rng: RandomNumberGenerator) -> Color:
	var hue: float = 0.28 + rng.randf_range(-0.03, 0.04)
	var value: float = rng.randf_range(0.26, 0.38)
	match facts.climate:
		WorldDef.Climate.FROZEN:
			return Color.from_hsv(0.4, 0.4, 0.2)
		WorldDef.Climate.TROPICAL:
			return Color.from_hsv(hue, 0.7, value + 0.12)
		WorldDef.Climate.TOXIC:
			return Color.from_hsv(0.78 + rng.randf_range(-0.05, 0.08), 0.45, value + 0.25)
		WorldDef.Climate.ARID:
			return Color.from_hsv(0.17, 0.4, value)
	return Color.from_hsv(hue, 0.5, value)


func _stand(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var is_fungus: bool = facts.climate == WorldDef.Climate.TOXIC
	var is_jungle: bool = facts.climate == WorldDef.Climate.TROPICAL
	var family: StringName = _family(facts)
	for index: int in DENSE_COUNT:
		var height: float = rng.randf_range(4.0, 8.0) * (1.4 if is_jungle else 1.0)
		var width: float = height * rng.randf_range(0.4, 0.55)
		var at: Vector3 = DroneScatter.in_view(spec, rng, 6.0, 42.0, 5.0)
		var kind: StringName = &"fungus" if is_fungus else &"tree"
		var size := Vector3(width, height * (0.6 if is_fungus else 1.0), width)
		var prop := DronePropSpec.create(kind, at, size, _leaf(facts, rng))
		if not is_fungus:
			prop.with_model(DroneModels.tree(family, index))
		spec.props.append(prop.with_yaw(rng.randf_range(0.0, TAU)))


## The kind of tree a stand grows: pines in the cold, twisted trees in dry heat, broad trees in
## the tropics, broad trees and pines mixed elsewhere.
static func _family(facts: WorldFacts) -> StringName:
	match facts.climate:
		WorldDef.Climate.FROZEN:
			return DroneModels.PINE
		WorldDef.Climate.ARID:
			return DroneModels.TWISTED_TREE
		WorldDef.Climate.TROPICAL:
			return DroneModels.COMMON_TREE
	return (
		DroneModels.PINE
		if facts.terrain == WorldDef.Terrain.MOUNTAINOUS
		else DroneModels.COMMON_TREE
	)


func _scrub(rng: RandomNumberGenerator, spec: DroneSetSpec, count: int, leaf: Color) -> void:
	for index: int in count:
		var at: Vector3 = DroneScatter.in_view(spec, rng, 4.0, 30.0, 4.0)
		var is_shrub: bool = index % 2 == 0
		var width: float = rng.randf_range(0.8, 1.8)
		var size := Vector3(width, width * 0.7, width) if is_shrub else Vector3(width, 0.7, width)
		var colour: Color = leaf.lightened(rng.randf_range(0.0, 0.15))
		var prop := DronePropSpec.create(&"shrub" if is_shrub else &"tuft", at, size, colour)
		spec.props.append(prop.with_yaw(rng.randf_range(0.0, TAU)))


func _rocks(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var base: Color = spec.ground_color.lerp(Color(0.45, 0.43, 0.41), 0.55).darkened(0.1)
	for _index: int in ROCK_COUNT:
		var at: Vector3 = DroneScatter.in_view(spec, rng, 4.0, 34.0, 4.0)
		var width: float = rng.randf_range(0.9, 2.6)
		var size := Vector3(width, width * rng.randf_range(0.5, 0.9), width * 0.8)
		var prop := DronePropSpec.create(
			&"rock", at, size, base.darkened(rng.randf_range(0.0, 0.2))
		)
		spec.props.append(prop.with_yaw(rng.randf_range(0.0, TAU)))


func _cracks(rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var dark: Color = spec.ground_color.darkened(0.5)
	for _index: int in CRACK_COUNT:
		var at: Vector3 = DroneScatter.in_view(spec, rng, 3.0, 26.0, 3.5)
		var size := Vector3(rng.randf_range(1.5, 4.5), 0.04, rng.randf_range(0.08, 0.2))
		at.y += 0.02
		spec.props.append(
			DronePropSpec.create(&"crack", at, size, dark).with_yaw(rng.randf_range(0.0, PI))
		)
