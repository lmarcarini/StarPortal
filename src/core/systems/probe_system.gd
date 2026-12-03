class_name ProbeSystem
extends SimSystem
## Moves the Drone each tick, after GateSystem (docs/content/location-record.md section 4,
## Steps 2 and 3; M11-04): a Drone rebuilt in the Workshop arrives in the bay; a Drone out is
## lost when the wormhole to its world closes first (&"wormhole_closed"), else its flight runs
## down and, on its last tick, ends with a seeded roll on the probes stream against the real
## Environmental and Hostile levels (and Technological with the Long-range flight): OK, FAILED
## (each module's readings kept at DroneRules.FAILURE_KEEP_PERCENT) or LOST (&"hazard": no
## readings, the loss marked on the record). The photo is always kept (DroneFlightEffects).
## Every flight that ends over its world makes it PROBED. A lost Drone is not replaced on its
## own; the player rebuilds it (OrderDroneCommand). Events: drone_landed(world id, outcome,
## modules read), drone_lost(world id, reason), drone_rebuilt(bay count), and the effects'
## horizon_record_taken, world_fact_raised, document_received and specimen_arrived.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)

## Id of the system and of its random stream.
const ID: StringName = &"probes"

var _documents: Array[DocumentDef] = []


## Creates the system over [param documents], the DocumentDefs whose first-photo documents a
## world's first flight delivers.
func _init(documents: Array[DocumentDef] = []) -> void:
	_documents = documents.duplicate()


## Returns &"probes".
func get_id() -> StringName:
	return ID


## Delivers rebuilt Drones, then moves the flight.
func tick(state: GameState) -> void:
	_deliver_rebuilt(state)
	_move_flight(state)


func _deliver_rebuilt(state: GameState) -> void:
	var probes: ProbesState = state.probes
	while not probes.reorders.is_empty() and probes.reorders[0] <= state.clock.tick:
		probes.reorders.pop_front()
		probes.rack += 1
		state.events.post(&"drone_rebuilt", [probes.rack])


func _move_flight(state: GameState) -> void:
	var flight: DroneFlight = state.probes.flight
	if flight == null:
		return
	if not _is_open_to(state, flight.world_id):
		state.probes.flight = null
		state.events.post(&"drone_lost", [flight.world_id, &"wormhole_closed"])
		return
	flight.ticks_left -= 1
	if flight.ticks_left <= 0:
		_land(state, flight.world_id)


## Ends the flight over [param world_id]: the roll, the photo, the readings kept, the bay.
func _land(state: GameState, world_id: StringName) -> void:
	state.probes.flight = null
	var modules: Array[DroneRules.Module] = DroneRules.fitted(state)
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	var outcome: DroneRules.Outcome = _roll_outcome(state, facts, modules)
	DroneFlightEffects.photograph(state, world_id, _documents)
	WorldProgress.raise_status(state, world_id, WorldsState.WorldStatus.PROBED)
	if outcome == DroneRules.Outcome.LOST:
		if facts != null:
			var category: ThreatRules.Category = DroneRules.likeliest_category(facts, modules)
			DroneFlightEffects.record_loss(state, world_id, category)
		state.events.post(&"drone_lost", [world_id, &"hazard"])
		return
	var read: Array[int] = []
	for module: DroneRules.Module in modules:
		if outcome == DroneRules.Outcome.OK or _keeps_reading(state):
			DroneFlightEffects.read(state, world_id, module)
			read.append(module as int)
	state.probes.rack += 1
	state.events.post(&"drone_landed", [world_id, outcome as int, read])


func _roll_outcome(
	state: GameState, facts: WorldFacts, modules: Array[DroneRules.Module]
) -> DroneRules.Outcome:
	if facts == null:
		return DroneRules.Outcome.OK
	var level: ThreatRules.Level = DroneRules.risk_level(facts, modules)
	var failure: int = DroneRules.failure_percent(state.balance, level)
	var loss: int = DroneRules.loss_percent(state.balance, level)
	if failure + loss <= 0:
		return DroneRules.Outcome.OK
	return DroneRules.outcome(state.random.stream(ID).randi_range(0, 99), failure, loss)


func _keeps_reading(state: GameState) -> bool:
	return state.random.stream(ID).randi_range(0, 99) < DroneRules.FAILURE_KEEP_PERCENT


func _is_open_to(state: GameState, world_id: StringName) -> bool:
	return (
		state.gate.mode == GateState.RingMode.LOCKED and state.gate.connected_world_id == world_id
	)
