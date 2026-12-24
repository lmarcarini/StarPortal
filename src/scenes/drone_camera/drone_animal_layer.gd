class_name DroneAnimalLayer
extends DroneSetLayer
## The signs of animals: tracks and bones where there are signs, a nest and a few distant animals
## where they are present, and bigger tracks, bones and animals where they are large. Cue:
## animals.
## Bible: docs/content/location-record.md section 4 (photo cues)

const _BONE: Color = Color("#d9d3bf")
const _NEST: Color = Color("#8a7448")
const _HIDE: Color = Color("#5b4630")


func layer_id() -> StringName:
	return &"animals"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	if not spec.cues.has(PhotoCues.Cue.ANIMALS):
		return
	var big: float = 1.8 if facts.animals == WorldDef.Animals.LARGE else 1.0
	var dark: Color = spec.ground_color.darkened(0.55)
	for _index: int in 3:
		_add(spec, rng, _proto(&"tracks", Vector3(3.5, 0.04, 0.5) * big, dark), Vector2(4.0, 20.0))
	for _index: int in 2:
		_add(spec, rng, _proto(&"bones", Vector3(1.4, 0.07, 0.9) * big, _BONE), Vector2(5.0, 24.0))
	if facts.animals == WorldDef.Animals.SIGNS:
		return
	_add(spec, rng, _proto(&"nest", Vector3(1.4, 0.5, 1.4) * big, _NEST), Vector2(6.0, 22.0))
	_add_in_plain_sight(spec, rng, _proto(&"animal", Vector3(1.5, 1.0, 0.6) * big, _HIDE))
	for _index: int in 2 if facts.animals == WorldDef.Animals.LARGE else 1:
		var colour: Color = _HIDE.lightened(rng.randf_range(0.0, 0.2))
		_add(
			spec, rng, _proto(&"animal", Vector3(1.5, 1.0, 0.6) * big, colour), Vector2(14.0, 40.0)
		)


func _proto(kind: StringName, size: Vector3, colour: Color) -> DronePropSpec:
	return DronePropSpec.create(kind, Vector3.ZERO, size, colour)


## Places [param prop] level with the Ring and to one side of it, where the photo surely shows it.
func _add_in_plain_sight(
	spec: DroneSetSpec, rng: RandomNumberGenerator, prop: DronePropSpec
) -> void:
	var side: float = rng.randf_range(4.8, 6.5) * (1.0 if rng.randf() < 0.5 else -1.0)
	prop.position = DroneScatter.at(spec, DroneScatter.ring_ahead(spec) + 0.5, side)
	if spec.water != null and spec.water.edge(Vector2(prop.position.x, prop.position.z)) > -1.0:
		_add(spec, rng, prop, Vector2(8.0, 16.0))
		return
	DroneScatter.clear_view(spec, prop.position)
	spec.props.append(prop.with_yaw(rng.randf_range(0.0, TAU)))


## Places [param prop] somewhere [param distance].x to .y metres ahead of the camera.
func _add(
	spec: DroneSetSpec, rng: RandomNumberGenerator, prop: DronePropSpec, distance: Vector2
) -> void:
	prop.position = DroneScatter.in_view(spec, rng, distance.x, distance.y, 4.5)
	prop.position.y += 0.02
	spec.props.append(prop.with_yaw(rng.randf_range(0.0, TAU)))
