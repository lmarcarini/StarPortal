class_name DroneHeatLayer
extends DroneSetLayer
## What only the Drone's thermal camera shows (research E16): warm bodies the plain picture does
## not, as hidden props DroneSetRenderer builds unseen until DroneThermal turns the view on.
## Animals in cover where the world has animals (one where there are only signs), and where
## people live, a settlement at the edge of the view: a few warm houses and people around them.
## Only the feed of a Drone with the thermal camera runs it (DroneSetBuilder.thermal_layers);
## it runs last, on its own generator, so the plain picture is the same with or without it.
## Bible: docs/content/location-record.md section 4 (Step 3, upgrades)

## The kinds this layer places (DroneThermal builds them).
const ANIMAL: StringName = &"heat_animal"
const PERSON: StringName = &"heat_person"
const HOUSE: StringName = &"heat_house"
## Animals in cover by WorldDef.Animals (NONE, SIGNS, PRESENT, LARGE).
const ANIMALS_IN_COVER: Array[int] = [0, 1, 2, 3]
const _WARM: Color = Color(1.0, 0.9, 0.7)


func layer_id() -> StringName:
	return &"heat"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	var big: float = 1.8 if facts.animals == WorldDef.Animals.LARGE else 1.0
	for _index: int in ANIMALS_IN_COVER[facts.animals]:
		var at: Vector3 = DroneScatter.in_view(spec, rng, 12.0, 44.0, 4.5)
		_place(spec, ANIMAL, at, Vector3(1.5, 1.0, 0.6) * big)
	if DroneRules.has_people(facts):
		_settlement(spec, rng)


func _settlement(spec: DroneSetSpec, rng: RandomNumberGenerator) -> void:
	var centre: Vector3 = DroneScatter.in_view(spec, rng, 26.0, 38.0, 10.0)
	for _index: int in 3:
		var at: Vector3 = _near(spec, rng, centre, 6.0)
		_place(spec, HOUSE, at, Vector3(3.2, 2.4, 3.2))
	for _index: int in 5:
		_place(spec, PERSON, _near(spec, rng, centre, 10.0), Vector3(0.5, 1.75, 0.5))


func _near(
	spec: DroneSetSpec, rng: RandomNumberGenerator, centre: Vector3, spread: float
) -> Vector3:
	var at: Vector3 = (
		centre + Vector3(rng.randf_range(-spread, spread), 0, rng.randf_range(-spread, spread))
	)
	at.x = clampf(at.x, -DroneScatter.EDGE, DroneScatter.EDGE)
	at.z = clampf(at.z, -DroneScatter.EDGE, DroneScatter.EDGE)
	at.y = spec.ground_height(at.x, at.z)
	return at


## Places a warm [param kind] of [param size] at [param at], turned by where it stands.
func _place(spec: DroneSetSpec, kind: StringName, at: Vector3, size: Vector3) -> void:
	var prop := DronePropSpec.create(kind, at, size, _WARM)
	spec.props.append(prop.with_yaw(fposmod(at.x * 1.7 + at.z * 0.9, TAU)))
