class_name SaveStepV37
extends RefCounted
## Save step v36 -> v37 (M11-04, docs/content/location-record.md section 4): the Drone replaces
## the pole camera, the sample canister and the MOTH. The worlds lose the pole camera's two
## fields; the probes lose the canister's fields, the MOTH run and the Ring scans, and gain
## "flight" (none: a MOTH out is back in the bay) and "losses" (none). The bay holds one Drone:
## any MOTH in the rack or out becomes the Drone in the bay; with none there, the earliest
## rebuild on order stays. The counter of Drone flights starts at the MOTH runs and canisters
## sent. Pure.
## Bible: technical-architecture.md#save-system

## Counters the Drone flights counter starts from.
const OLD_COUNTERS: Array[String] = ["count_moth_runs", "count_canisters_sent"]
## The new counter.
const DRONE_COUNTER: String = "count_drone_flights"


## Returns [param data] (a whole save file at v36) with its state at v37; the input is not
## modified.
static func migrate(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var state: Dictionary = _dict(result.get("state"))
	var worlds: Dictionary = _dict(state.get("worlds"))
	worlds.erase("pole_camera_world_id")
	worlds.erase("pole_camera_ticks_left")
	if state.has("probes"):
		state["probes"] = _probes(_dict(state.get("probes")))
	if state.has("flags"):
		_count_flights(_dict(state.get("flags")))
	return result


## [param probes] at v36 as v37 probes data.
static func _probes(probes: Dictionary) -> Dictionary:
	var rack: int = _int(probes.get("rack"))
	if probes.get("moth") is Dictionary:
		rack += 1
	var reorders: Array = []
	var old_reorders: Variant = probes.get("reorders")
	if rack <= 0 and old_reorders is Array:
		var old_list: Array = old_reorders
		if not old_list.is_empty():
			reorders.append(old_list[0])
	var photos: Variant = probes.get("photos", [])
	return {
		"flight": null,
		"rack": mini(rack, DroneRules.BAY_SIZE),
		"reorders": reorders,
		"photos": photos if photos is Array else [],
		"losses": {},
	}


## Starts the Drone flights counter of [param flags] at the old counters' sum, when any.
static func _count_flights(flags: Dictionary) -> void:
	var total: int = 0
	for key: String in OLD_COUNTERS:
		total += _int(flags.get(key))
	if total > 0 and not flags.has(DRONE_COUNTER):
		flags[DRONE_COUNTER] = total


## [param value] as a whole number; 0 when it is not a number.
static func _int(value: Variant) -> int:
	if value is int or value is float:
		return type_convert(value, TYPE_INT)
	return 0


## [param value] when it is a dictionary (the same object), else a new empty one.
static func _dict(value: Variant) -> Dictionary:
	if value is Dictionary:
		var found: Dictionary = value
		return found
	return {}
