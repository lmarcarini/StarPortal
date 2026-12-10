class_name FirstTripCondition
extends ConditionDef
## One step of the liaison's second request (the first trip): the first world dialed, a team
## sent there, a report on it sent. Read by ProgressConditions through ScriptedTrip, which
## keeps the steps (owner playtest 2026-12-10).
## Bible: docs/content/location-record.md section 1

## One ScriptedTrip step (&"dial", &"team" or &"report").
@export var line: StringName = &""


## Returns the step's FIRST_TRIP_* key.
func reason_key() -> StringName:
	return StringName("FIRST_TRIP_" + String(line).to_upper())
