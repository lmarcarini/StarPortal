@abstract class_name DroneSetLayer
extends RefCounted
## One layer of a Drone set: reads the world's facts and writes its own part of a DroneSetSpec.
## DroneSetBuilder runs the layers in order, each with its own random generator seeded from the
## set's seed and the layer's id, so adding or changing one layer never moves what another
## places. Later cards add layers (terrain, sky and weather, photo cues, set pieces, ground
## photos) by extending this class and listing them in DroneSetBuilder.default_layers().
## Bible: docs/content/act1-locations.md section 6 (way 1)

## The layer's stable id (it seeds the layer's random generator).
@abstract func layer_id() -> StringName

## Writes the layer's part of [param spec] from [param facts], drawing randomness only from
## [param rng].
@abstract func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void
