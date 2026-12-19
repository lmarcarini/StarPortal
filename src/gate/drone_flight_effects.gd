class_name DroneFlightEffects
extends RefCounted
## What a Drone flight gives (docs/content/m18-simple-record.md section 1, item 5). A flight is
## instant: LaunchDroneCommand calls [method fly], which rolls once against the location's one
## threat level (DroneRules.risk_level) and applies everything at once.
## - The photo, always (also on a loss: it is taken before the cut): the world's horizon record
##   (the first photo) delivers its ON_FIRST_LOCK documents.
## - The three Drone facts, known: Biome (the CLIMATE fact), Atmosphere and Temperature. Nothing
##   else: no photo estimates, no threat categories, nothing from the thermal camera, which is
##   only a way of seeing on the feed.
## - A loss: one more "Drone lost: cause unknown" on the world (ProbesState.losses).
## Every flight makes its world PROBED. Events: drone_landed(world id) or drone_lost(world id,
## &"hazard"), and the photo's horizon_record_taken, world_fact_raised and document_received.
## Call only from Command.apply().
## Bible: docs/content/m18-simple-record.md section 1; location-record.md section 4 (Step 3)

## Id of the random stream a flight rolls on.
const STREAM: StringName = &"probes"
## Source id of every report fact a Drone flight raises.
const SOURCE: StringName = &"drone"

const _F := WorldReport.Fact
const _FAIR := WorldReport.Confidence.FAIR
## The facts a flight makes known: Biome (CLIMATE), Atmosphere and Temperature.
const DRONE_FACTS: Array[WorldReport.Fact] = [_F.CLIMATE, _F.ATMOSPHERE, _F.TEMPERATURE]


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
## first-photo documents, and the three Drone facts.
static func photograph(
	state: GameState, world_id: StringName, documents: Array[DocumentDef]
) -> void:
	state.probes.add_photo(world_id, "wide", &"", state.clock.tick)
	for fact: WorldReport.Fact in DRONE_FACTS:
		_raise(state, world_id, fact, _FAIR)
	LoreRules.reveal_drone(state, world_id)
	if not state.worlds.is_horizon_record_taken(world_id):
		state.worlds.horizon_records[world_id] = true
		state.events.post(&"horizon_record_taken", [world_id])
		DocumentDelivery.deliver_first_photo_documents(state, world_id, documents)


## A Drone lost over [param world_id]: counted on the world, with the category it most likely
## met (ProbesState.losses keeps it); nothing is raised in the record.
static func record_loss(
	state: GameState, world_id: StringName, category: ThreatRules.Category
) -> void:
	state.probes.add_loss(world_id, category)


static func _roll(state: GameState, facts: WorldFacts) -> DroneRules.Outcome:
	if facts == null:
		return DroneRules.Outcome.OK
	var loss: int = DroneRules.loss_percent(state.balance, DroneRules.risk_level(facts))
	if loss <= 0:
		return DroneRules.Outcome.OK
	return DroneRules.outcome(state.random.stream(STREAM).randi_range(0, 99), loss)


static func _raise(
	state: GameState,
	world_id: StringName,
	fact: WorldReport.Fact,
	confidence: WorldReport.Confidence
) -> void:
	WorldProgress.raise_fact(
		state, WorldProgress.FactChange.create(world_id, fact, confidence, SOURCE)
	)
