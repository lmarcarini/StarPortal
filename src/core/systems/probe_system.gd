class_name ProbeSystem
extends SimSystem
## Moves the Drone's bay each tick, after GateSystem (docs/content/location-record.md section 4,
## Steps 2 and 3; M11-04): a Drone rebuilt in the Workshop arrives in the bay. A flight takes
## no game time (2026-12-13; LaunchDroneCommand flies it), so the only flight left to move is
## one an older save held out: it is put back in the bay. A lost Drone is not replaced on its
## own; the player rebuilds it (OrderDroneCommand). Events: drone_rebuilt(bay count).
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)

## Id of the system.
const ID: StringName = &"probes"


## Returns &"probes".
func get_id() -> StringName:
	return ID


## Delivers rebuilt Drones, and puts back a flight an older save held out.
func tick(state: GameState) -> void:
	var probes: ProbesState = state.probes
	if probes.flight != null:
		probes.flight = null
		probes.rack += 1
	while not probes.reorders.is_empty() and probes.reorders[0] <= state.clock.tick:
		probes.reorders.pop_front()
		probes.rack += 1
		state.events.post(&"drone_rebuilt", [probes.rack])
