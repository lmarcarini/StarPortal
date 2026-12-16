class_name DroneFlightEffects
extends RefCounted
## What a Drone flight gives (docs/content/location-record.md section 4, Steps 2 and 3). Since
## 2026-12-13 a flight is instant: LaunchDroneCommand calls [method fly], which rolls once
## against the real Environmental and Hostile levels and applies everything at once.
## - The photo, always (also on a loss: it is taken before the cut): the world's horizon record
##   (the first photo) delivers its ON_FIRST_LOCK documents; the fields a photo shows Estimated
##   (location type, climate, terrain, weather, water, plants, animals, structures, Ring site,
##   sky, atmosphere, life) and every category the photo cues bear on (PhotoCues) Estimated.
## - A loss: one more "Drone lost: cause unknown" on the world (ProbesState.losses), pointing at
##   the likeliest category, which is Estimated at least.
## - With the thermal camera (research E16, DroneRules.has_thermal): animals and life Fair, and
##   what shows warm Estimated: Hostile for animals or guards, Inhabitants for
##   people.
## Every flight makes its world PROBED. Events: drone_landed(world id) or drone_lost(world id,
## &"hazard"), and the photo's horizon_record_taken, world_fact_raised and document_received.
## Call only from Command.apply().
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)

## Id of the random stream a flight rolls on.
const STREAM: StringName = &"probes"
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


## Flies the Drone over [param world_id]: the roll, the photo, then back in the bay or lost.
## Returns the outcome.
static func fly(state: GameState, world_id: StringName) -> DroneRules.Outcome:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	var outcome: DroneRules.Outcome = _roll(state, facts)
	photograph(state, world_id, state.document_defs)
	WorldProgress.raise_status(state, world_id, WorldsState.WorldStatus.PROBED)
	if outcome == DroneRules.Outcome.LOST:
		if facts != null:
			record_loss(state, world_id, DroneRules.likeliest_category(facts))
		state.events.post(&"drone_lost", [world_id, &"hazard"])
		return outcome
	state.probes.rack += 1
	state.events.post(&"drone_landed", [world_id])
	return outcome


## The photo of [param world_id]: the wide photo, the horizon record with [param documents]'
## first-photo documents, and the Estimated fields and categories.
static func photograph(
	state: GameState, world_id: StringName, documents: Array[DocumentDef]
) -> void:
	state.probes.add_photo(world_id, "wide", &"", state.clock.tick)
	for fact: WorldReport.Fact in PHOTO_FACTS:
		_raise(state, world_id, fact, _POOR)
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts != null:
		var cues: Array[PhotoCues.Cue] = PhotoCues.cues_of(facts)
		for estimate: PhotoCues.Estimate in PhotoCues.estimates(cues, false):
			if estimate.is_known:
				_raise_category(state, world_id, estimate.category, _POOR)
		if DroneRules.has_thermal(state):
			_read_heat(state, world_id, facts)
	LoreRules.reveal_drone(state, world_id)
	if not state.worlds.is_horizon_record_taken(world_id):
		state.worlds.horizon_records[world_id] = true
		state.events.post(&"horizon_record_taken", [world_id])
		DocumentDelivery.deliver_first_photo_documents(state, world_id, documents)


## A Drone lost over [param world_id], pointing at [param category]: counted on the world and
## the category Estimated at least.
static func record_loss(
	state: GameState, world_id: StringName, category: ThreatRules.Category
) -> void:
	state.probes.add_loss(world_id, category)
	_raise_category(state, world_id, category, _POOR)


## The thermal camera's reading of [param facts]: what shows warm.
static func _read_heat(state: GameState, world_id: StringName, facts: WorldFacts) -> void:
	_raise(state, world_id, _F.ANIMALS, _FAIR)
	_raise(state, world_id, _F.LIFE, _FAIR)
	if facts.animals != WorldDef.Animals.NONE or facts.is_guarded:
		_raise_category(state, world_id, ThreatRules.Category.HOSTILE, _POOR)
	if DroneRules.has_people(facts):
		_raise_category(state, world_id, ThreatRules.Category.INHABITANTS, _POOR)


static func _roll(state: GameState, facts: WorldFacts) -> DroneRules.Outcome:
	if facts == null:
		return DroneRules.Outcome.OK
	var loss: int = DroneRules.loss_percent(state.balance, DroneRules.risk_level(facts))
	if loss <= 0:
		return DroneRules.Outcome.OK
	return DroneRules.outcome(state.random.stream(STREAM).randi_range(0, 99), loss)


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
