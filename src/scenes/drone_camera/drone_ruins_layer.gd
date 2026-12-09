class_name DroneRuinsLayer
extends DroneSetLayer
## Ruins beyond the Ring: broken walls and columns where there are ruins, cut blocks and carved
## slabs where the stone is only worked. Cue: ruins.
## Bible: docs/content/location-record.md section 4 (photo cues)


func layer_id() -> StringName:
	return &"ruins"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	if not spec.cues.has(PhotoCues.Cue.RUINS):
		return
	var is_worked_only: bool = (
		facts.structures == WorldDef.Structures.WORKED_STONE
		and facts.location_type != WorldDef.LocationType.RUINS
	)
	var stone: Color = spec.ground_color.lerp(Color(0.55, 0.53, 0.5), 0.6)
	var centre: Vector3 = DroneScatter.in_view(spec, rng, 18.0, 28.0, 8.0)
	for _index: int in 0 if is_worked_only else 4:
		var wall := Vector3(rng.randf_range(4.0, 7.0), rng.randf_range(2.0, 3.4), 0.6)
		_place(spec, rng, centre, _proto(&"ruin_wall", wall, stone))
		var column := Vector3(rng.randf_range(0.8, 1.1), rng.randf_range(2.5, 4.2), 0.9)
		_place(spec, rng, centre, _proto(&"ruin_column", column, stone.lightened(0.05)))
	for _index: int in 5 if is_worked_only else 3:
		var side: float = rng.randf_range(0.7, 1.4)
		var block := Vector3(side, side * 0.7, side)
		_place(spec, rng, centre, _proto(&"stone_block", block, stone.darkened(0.08)))
	for _index: int in 2 if is_worked_only else 1:
		_place(
			spec, rng, centre, _proto(&"carved_slab", Vector3(1.6, 2.4, 0.35), stone.lightened(0.1))
		)


func _proto(kind: StringName, size: Vector3, colour: Color) -> DronePropSpec:
	return DronePropSpec.create(kind, Vector3.ZERO, size, colour)


## Puts [param prop] within a few metres of [param centre], on the ground, turned at random.
func _place(
	spec: DroneSetSpec, rng: RandomNumberGenerator, centre: Vector3, prop: DronePropSpec
) -> void:
	var offset := Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(0.5, 6.5)
	prop.position = Vector3(centre.x + offset.x, 0.0, centre.z + offset.y)
	prop.position.y = spec.ground_height(prop.position.x, prop.position.z)
	spec.props.append(prop.with_yaw(rng.randf_range(0.0, TAU)))
