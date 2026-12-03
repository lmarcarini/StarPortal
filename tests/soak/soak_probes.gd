class_name SoakProbes
extends RefCounted
## The soak bot's Drone (M11-04): on an open wormhole to a world not yet Probed, or a Probed
## one whose report shows a MED or HIGH threat while money allows and the Drone has flown over
## it fewer than MAX_FLIGHTS times, it sends the Drone, first rebuilding a lost one when the bay
## is empty. While the Drone is out it reports itself busy,
## so the bot keeps the wormhole open; flights land, fail or are lost, and only the wormhole's
## own limits cut one off. Deterministic: no random draws.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)

## Drone outcomes the soak must see at least once (outcome_key()).
const OUTCOMES: Array[String] = [
	"drone_landed:ok",
	"drone_landed:failed",
	"drone_lost:hazard",
]
## Funds a Probed world's further flights need, in $k.
const REPROBE_FUNDS_K: int = 3000
## Most flights over one world (a flight is free, so the bot would otherwise fly until the
## wormhole closed on the Drone).
const MAX_FLIGHTS: int = 2


## Submits at most one Drone command on [param simulation]; true when it did or the Drone is
## still out (the bot must not close the wormhole yet).
static func work(simulation: Simulation) -> bool:
	var state: GameState = simulation.state
	var world_id: StringName = state.gate.connected_world_id
	if state.probes.is_flight_out():
		return true
	var report: WorldReport = state.worlds.report_of(world_id)
	if (
		state.worlds.has_reached(world_id, WorldsState.WorldStatus.PROBED)
		and not _probe_again(state, world_id, report)
	):
		return false
	if state.probes.rack == 0 and DroneRules.owned(state) < DroneRules.BAY_SIZE:
		return _try(simulation, OrderDroneCommand.new())
	return _try(simulation, LaunchDroneCommand.new())


## True when a Probed world is worth another flight: its report shows a MED or HIGH threat
## (where Drones fail and are lost) and the budget holds REPROBE_FUNDS_K.
static func _probe_again(state: GameState, world_id: StringName, report: WorldReport) -> bool:
	if state.budget.funds_k < REPROBE_FUNDS_K or _flights_over(state, world_id) >= MAX_FLIGHTS:
		return false
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	var reading: WorldReportRules.ThreatReading = WorldReportRules.threat_reading(
		world_id, facts.threat, report.confidence_of(WorldReport.Fact.THREAT)
	)
	return reading.low >= WorldDef.Threat.MED


## Flights that brought a photo of [param world_id] (landed or lost to the world).
static func _flights_over(state: GameState, world_id: StringName) -> int:
	var flights: int = 0
	for photo: Dictionary in state.probes.photos:
		if photo["world_id"] == String(world_id) and photo["kind"] == "wide":
			flights += 1
	return flights


static func _try(simulation: Simulation, command: Command) -> bool:
	if not command.validate(simulation.state).is_ok:
		return false
	return simulation.submit(command).is_ok


## The outcome a domain event [param event_name] with [param args] counts as:
## "drone_landed:<outcome name>" or "drone_lost:<reason>"; "" for events that are not Drone
## outcomes.
static func outcome_key(event_name: StringName, args: Array) -> String:
	match event_name:
		&"drone_landed":
			var outcome: int = args[1]
			return "drone_landed:" + DroneRules.OUTCOME_NAMES[outcome]
		&"drone_lost":
			return "drone_lost:" + str(args[1])
	return ""
