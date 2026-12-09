class_name WorldFacts
extends RefCounted
## The true facts of one world: what the probes and teams reveal, field by field, at the
## confidence the WorldReport holds. Authored worlds copy theirs from the WorldDef; procedural
## worlds derive theirs from the world id (WorldFactRules). Derived data, never saved.
## Bible: docs/content/m3-beyond-the-ring.md section 2 (World Report fields) and section 3

## The world's id; a picture seeds its variation from it.
var world_id: StringName = &""
## The land.
var biome: WorldDef.Biome = WorldDef.Biome.BARREN
## The air.
var atmosphere: WorldDef.Atmosphere = WorldDef.Atmosphere.NONE
## The sky over the Ring.
var sky: WorldDef.SkyColour = WorldDef.SkyColour.BLACK
## The sun as seen from the Ring.
var sun: WorldDef.Sun = WorldDef.Sun.WHITE
## Surface temperature at the Ring, in whole degrees Celsius: the average.
var temperature_c: int = 0
## The coldest the surface gets, in whole degrees Celsius; at most temperature_c.
var temperature_coldest_c: int = 0
## The hottest the surface gets, in whole degrees Celsius; at least temperature_c.
var temperature_hottest_c: int = 0
## Background radiation.
var radiation: WorldDef.Radiation = WorldDef.Radiation.NORMAL
## True biohazard; never UNKNOWN.
var biohazard: WorldDef.Biohazard = WorldDef.Biohazard.NONE
## True life; never UNKNOWN.
var life: WorldDef.Life = WorldDef.Life.NONE
## True structures; never UNKNOWN.
var structures: WorldDef.Structures = WorldDef.Structures.NONE
## True when armed guards hold the Ring (WorldRecord.is_guarded): a reason a good threat shows.
var is_guarded: bool = false
## True threat; never UNKNOWN: the highest threat category of these facts
## (ThreatRules.world_threat), set by from_def() and WorldFactRules.derive(). Read it only through
## WorldReportRules, which narrows it by confidence, so the player never sees it unnarrowed.
var threat: WorldDef.Threat = WorldDef.Threat.LOW
## Named things a team or the MOTH can go to, in listing order (0 to 2 for procedural worlds).
var targets: Array[WorldTarget] = []
## What kind of place it is (docs/content/location-record.md section 5, as the rest below).
var location_type: WorldDef.LocationType = WorldDef.LocationType.PLANET
## The broad climate.
var climate: WorldDef.Climate = WorldDef.Climate.TEMPERATE
## The ground around the Ring.
var terrain: WorldDef.Terrain = WorldDef.Terrain.FLAT
## The usual weather.
var weather: WorldDef.Weather = WorldDef.Weather.CALM
## The surface water.
var water: WorldDef.Water = WorldDef.Water.NONE
## Plant life.
var plants: WorldDef.Plants = WorldDef.Plants.NONE
## Animal life.
var animals: WorldDef.Animals = WorldDef.Animals.NONE
## Where the Ring stands.
var ring_site: WorldDef.RingSite = WorldDef.RingSite.OPEN
## True when marsh gas fouls the air near the ground.
var swamp_gas: bool = false
## Surface gravity, in percent of Earth's.
var gravity_percent: int = 100
## Length of the local day, in hours.
var day_length_hours: int = 24
## Strength of whatever does not fit.
var anomaly: WorldDef.Anomaly = WorldDef.Anomaly.NONE
## Mineral deposits.
var minerals: WorldDef.Amount = WorldDef.Amount.NONE
## Rare material.
var rare_material: WorldDef.Amount = WorldDef.Amount.NONE
## Energy potential.
var energy_potential: WorldDef.Amount = WorldDef.Amount.NONE
## Lore findings of an authored world, in order; procedural worlds have none.
var lore: Array[WorldLoreDef] = []
## Id of the hand-placed set piece of the Drone's picture; &"" for none (procedural worlds).
var set_piece: StringName = &""


## Returns the facts of the authored world [param def].
static func from_def(def: WorldDef) -> WorldFacts:
	var facts := WorldFacts.new()
	facts.world_id = def.id
	facts.biome = def.biome
	facts.sky = def.sky
	facts.sun = def.sun
	facts.atmosphere = def.atmosphere
	facts.temperature_c = def.temperature_c
	facts.radiation = def.radiation
	facts.biohazard = def.biohazard
	facts.life = def.life
	facts.structures = def.structures
	facts.is_guarded = def.is_guarded
	_copy_record_facts(def, facts)
	for target_def: WorldTargetDef in def.targets:
		var target := WorldTarget.create(target_def.id, target_def.name_key, target_def.is_object)
		target.marks_document_id = target_def.marks_document_id
		target.artefact_id = target_def.artefact_id
		facts.targets.append(target)
	facts.lore = def.lore.duplicate()
	facts.threat = ThreatRules.world_threat(facts)
	return facts


## Returns the target with [param target_id], or null.
func find_target(target_id: StringName) -> WorldTarget:
	for target: WorldTarget in targets:
		if target.id == target_id:
			return target
	return null


## Returns the scene every picture of this world reads.
func scene() -> WorldScene:
	var world_scene := WorldScene.new()
	world_scene.world_id = world_id
	world_scene.variation_seed = ConsoleLog.stable_hash(String(world_id))
	world_scene.biome = biome
	world_scene.sky = sky
	world_scene.sun = sun
	world_scene.atmosphere = atmosphere
	world_scene.life = life
	world_scene.structures = structures
	world_scene.targets = targets.duplicate()
	world_scene.facts = self
	return world_scene


## Copies the location record's facts of [param def] onto [param facts].
static func _copy_record_facts(def: WorldDef, facts: WorldFacts) -> void:
	facts.temperature_coldest_c = def.temperature_coldest_c
	facts.temperature_hottest_c = def.temperature_hottest_c
	facts.location_type = def.location_type
	facts.climate = def.climate
	facts.terrain = def.terrain
	facts.weather = def.weather
	facts.water = def.water
	facts.plants = def.plants
	facts.animals = def.animals
	facts.ring_site = def.ring_site
	facts.swamp_gas = def.swamp_gas
	facts.gravity_percent = def.gravity_percent
	facts.day_length_hours = def.day_length_hours
	facts.anomaly = def.anomaly
	facts.minerals = def.minerals
	facts.rare_material = def.rare_material
	facts.energy_potential = def.energy_potential
	facts.set_piece = def.set_piece
