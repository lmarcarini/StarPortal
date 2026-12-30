class_name DroneSetBuilder
extends RefCounted
## Builds the DroneSetSpec of a world: the facts and a seed in, a description out, by running a
## list of layers in order. Deterministic: the seed is the stable hash of the world id and every
## layer has its own generator. Pure; touches no Node.
## Bible: docs/content/act1-locations.md section 6 (way 1)


## The layers every set has, in order. Later cards append their layers here.
static func default_layers() -> Array[DroneSetLayer]:
	var layers: Array[DroneSetLayer] = []
	layers.append(DroneGroundLayer.new())
	layers.append(DroneRingLayer.new())
	layers.append(DroneSkyLayer.new())
	layers.append(DroneWeatherLayer.new())
	layers.append(DroneSurfaceLayer.new())
	layers.append(DroneWaterLayer.new())
	layers.append(DroneAnimalLayer.new())
	layers.append(DroneRuinsLayer.new())
	layers.append(DroneAnomalyLayer.new())
	layers.append(DroneSetPieceLayer.new())
	layers.append(DroneRingSiteLayer.new())
	layers.append(DroneHazardLayer.new())
	layers.append(DronePathLayer.new())
	layers.append(DroneHorizonLayer.new())
	layers.append(DroneOutlandLayer.new())
	layers.append(DroneMotionLayer.new())
	return layers


## The default layers and then DroneHeatLayer: the set of a feed with the thermal camera. The
## plain picture is the same; the heat layer's props are hidden until thermal is on.
static func thermal_layers() -> Array[DroneSetLayer]:
	var layers: Array[DroneSetLayer] = default_layers()
	layers.append(DroneHeatLayer.new())
	return layers


## Returns the set of [param scene]'s world as the Drone sees it, the wormhole it came through
## still open in the Ring (null when the scene has no facts).
## With [param thermal] the set also has DroneHeatLayer's hidden props.
static func for_scene(scene: WorldScene, thermal: bool = false) -> DroneSetSpec:
	if scene == null or scene.facts == null:
		return null
	var spec: DroneSetSpec = build(scene.facts, thermal_layers() if thermal else default_layers())
	spec.ring_open = true
	return spec


## Returns the set of [param facts], composed from [param layers] (the default list when empty).
static func build(facts: WorldFacts, layers: Array[DroneSetLayer] = []) -> DroneSetSpec:
	var spec := DroneSetSpec.new()
	spec.world_id = facts.world_id
	spec.seed_value = ConsoleLog.stable_hash(String(facts.world_id))
	spec.cues = PhotoCues.cues_of(facts)
	var run: Array[DroneSetLayer] = layers if not layers.is_empty() else default_layers()
	for layer: DroneSetLayer in run:
		var rng := RandomNumberGenerator.new()
		rng.seed = spec.seed_value ^ ConsoleLog.stable_hash(String(layer.layer_id()))
		layer.apply(facts, rng, spec)
		spec.layer_ids.append(layer.layer_id())
	return spec
