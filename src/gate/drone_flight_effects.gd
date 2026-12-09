class_name DroneFlightEffects
extends RefCounted
## What a Drone flight gives (docs/content/location-record.md section 4, Steps 2 and 3),
## applied by ProbeSystem when the flight ends, lost or not:
## - The photo, always: the wide photo and the sky photo; the world's horizon record (the first
##   photo) delivers its ON_FIRST_LOCK documents; the fields a photo shows Estimated (location
##   type, climate, terrain, weather, water, plants, animals, structures, Ring site, sky,
##   atmosphere, life) and every category the photo cues bear on (PhotoCues) Estimated.
## - Each module's readings: the Atmospheric sensor measures atmosphere, temperature, radiation,
##   gravity and climate (Environmental Measured); the Sampler arm biohazard, plants and
##   biological resources, with a hint of minerals (Biological Measured; a specimen comes home);
##   the Long-range flight terrain, water, animals, landmarks and targets, with a close look at
##   every target (Hostile Measured, Technological Estimated); the Field spectrometer energy and
##   rare materials as hints (Technological and Anomalous Measured).
## - A loss: one more "Drone lost: cause unknown" on the world (ProbesState.losses), pointing at
##   the likeliest category, which is Estimated at least.
## Call only from SimSystem.tick().
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)

## Source id of every report fact a Drone flight raises.
const SOURCE: StringName = &"drone"

const _F := WorldReport.Fact
const _POOR := WorldReport.Confidence.POOR
const _FAIR := WorldReport.Confidence.FAIR
## Facts the photo gives Estimated.
const PHOTO_FACTS: Array[WorldReport.Fact] = [
	_F.LOCATION_TYPE,
	_F.STAR_SYSTEM,
	_F.CLIMATE,
	_F.TERRAIN,
	_F.WEATHER,
	_F.ATMOSPHERE,
	_F.WATER,
	_F.RING_SITE,
	_F.PLANTS,
	_F.ANIMALS,
	_F.LIFE,
	_F.STRUCTURES,
	_F.THREAT,
]
## Facts each module measures (FAIR), indexed by DroneRules.Module value.
const MEASURES: Array[Array] = [
	[
		_F.ATMOSPHERE,
		_F.TEMPERATURE,
		_F.RADIATION,
		_F.GRAVITY,
		_F.CLIMATE,
		_F.THREAT_ENVIRONMENTAL,
	],
	[_F.BIOHAZARD, _F.PLANTS, _F.BIOLOGICAL_RESOURCES, _F.THREAT_BIOLOGICAL],
	[_F.TERRAIN, _F.WATER, _F.ANIMALS, _F.LANDMARKS, _F.TARGETS, _F.THREAT_HOSTILE],
	[_F.THREAT_TECHNOLOGICAL, _F.THREAT_ANOMALOUS],
]
## Facts each module hints at (POOR), indexed by DroneRules.Module value.
const HINTS: Array[Array] = [
	[],
	[_F.MINERALS],
	[_F.THREAT_TECHNOLOGICAL],
	[_F.ENERGY_POTENTIAL, _F.RARE_MATERIAL],
]


## The photo of [param world_id]: photos, horizon record with [param documents]' first-photo
## documents, and the Estimated fields and categories.
static func photograph(
	state: GameState, world_id: StringName, documents: Array[DocumentDef]
) -> void:
	state.probes.add_photo(world_id, "wide", &"", state.clock.tick)
	state.probes.add_photo(world_id, "sky", &"", state.clock.tick)
	for fact: WorldReport.Fact in PHOTO_FACTS:
		_raise(state, world_id, fact, _POOR)
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts != null:
		var cues: Array[PhotoCues.Cue] = PhotoCues.cues_of(facts)
		for estimate: PhotoCues.Estimate in PhotoCues.estimates(cues, false):
			if estimate.is_known:
				_raise_category(state, world_id, estimate.category, _POOR)
	LoreRules.reveal_drone(state, world_id)
	if not state.worlds.is_horizon_record_taken(world_id):
		state.worlds.horizon_records[world_id] = true
		state.events.post(&"horizon_record_taken", [world_id])
		DocumentDelivery.deliver_first_photo_documents(state, world_id, documents)


## The readings of [param module] over [param world_id].
static func read(state: GameState, world_id: StringName, module: DroneRules.Module) -> void:
	for fact: WorldReport.Fact in HINTS[module]:
		_raise(state, world_id, fact, _POOR)
	for fact: WorldReport.Fact in MEASURES[module]:
		_raise(state, world_id, fact, _FAIR)
	match module:
		DroneRules.Module.SAMPLER:
			SpecimenRules.add(state, world_id)
		DroneRules.Module.LONG_RANGE:
			_close_looks(state, world_id)


## A Drone lost over [param world_id], pointing at [param category]: counted on the world and
## the category Estimated at least.
static func record_loss(
	state: GameState, world_id: StringName, category: ThreatRules.Category
) -> void:
	state.probes.add_loss(world_id, category)
	_raise_category(state, world_id, category, _POOR)


## A close look at every target of [param world_id]: a photo of it, an object marked
## recoverable, and its marks document filed in the Archive.
static func _close_looks(state: GameState, world_id: StringName) -> void:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null:
		return
	for target: WorldTarget in facts.targets:
		state.probes.add_photo(world_id, "close_look", target.id, state.clock.tick)
		if target.is_object:
			WorldProgress.raise_target(state, world_id, target.id, TargetStates.State.RECOVERABLE)
		var marks: StringName = target.marks_document_id
		if not marks.is_empty() and not state.archive.has_document(marks):
			DeliverDocumentCommand.deliver(state, marks)


static func _raise_category(
	state: GameState,
	world_id: StringName,
	category: ThreatRules.Category,
	confidence: WorldReport.Confidence
) -> void:
	_raise(state, world_id, WorldProgress.category_fact(category), confidence)


static func _raise(
	state: GameState,
	world_id: StringName,
	fact: WorldReport.Fact,
	confidence: WorldReport.Confidence
) -> void:
	WorldProgress.raise_fact(
		state, WorldProgress.FactChange.create(world_id, fact, confidence, SOURCE)
	)
