class_name DroneFlight
extends RefCounted
## Saved state of the Drone out through the wormhole (M11-04): the world it flies over and the
## ticks until it is back. Since 2026-12-13 a flight takes no game time, so only an older save
## holds one; ProbeSystem puts it back in the bay on the next tick.
## Saved shape: {"world_id", "ticks_left"}.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)

## The longest flight an older save can hold (the old flight with the Long-range module).
const LONGEST_TICKS: int = 10

## The world the Drone is over.
var world_id: StringName = &""
## Ticks until the flight ends; at least 1 while out.
var ticks_left: int = 0


## Returns a flight over [param world] lasting [param ticks].
static func create(world: StringName, ticks: int) -> DroneFlight:
	var flight := DroneFlight.new()
	flight.world_id = world
	flight.ticks_left = ticks
	return flight


## Returns JSON-safe data.
func to_dict() -> Dictionary:
	return {"world_id": String(world_id), "ticks_left": ticks_left}


## Builds a flight from saved [param data]. Call validate_dict() first for untrusted data.
static func from_dict(data: Dictionary) -> DroneFlight:
	var flight := DroneFlight.new()
	flight.world_id = StringName(str(data.get("world_id", "")))
	flight.ticks_left = type_convert(data.get("ticks_left", 0), TYPE_INT)
	return flight


## Errors for saved [param data], empty when valid: a non-empty "world_id" and "ticks_left"
## from 1 to LONGEST_TICKS.
static func validate_dict(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if not data.get("world_id") is String or str(data.get("world_id")).is_empty():
		errors.append("flight 'world_id' is not a non-empty string")
	var longest: int = LONGEST_TICKS
	var ticks: Variant = data.get("ticks_left")
	var count: float = type_convert(ticks, TYPE_FLOAT) if JsonLimits.is_exact_int(ticks) else 0.0
	if count < 1 or count > longest:
		errors.append("flight 'ticks_left' is not a whole number from 1 to %d" % longest)
	return errors
