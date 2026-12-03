class_name ProbesSaveChecks
extends RefCounted
## Validation of saved ProbesState data. Pure static.
## Bible: docs/content/m3-beyond-the-ring.md section 9 (saves)

## Photo kinds a save may hold.
const PHOTO_KINDS: Array[String] = ["wide", "sky", "close_look"]


## Errors for saved probes [param data], empty when valid: "flight" null or valid DroneFlight
## data; "rack" from 0 to BAY_SIZE and, with the Drone out and those being rebuilt, at most
## BAY_SIZE Drones; "reorders" whole ticks; "photos" objects with a world id, a kind, a target id
## string and a tick; "losses" an object of world ids mapped to objects of category names and
## whole counts.
static func errors(data: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var flight_data: Variant = data.get("flight")
	if flight_data is Dictionary:
		var flight_dict: Dictionary = flight_data
		found.append_array(DroneFlight.validate_dict(flight_dict))
	elif flight_data != null:
		found.append("'flight' is not an object or null")
	found.append_array(_rack_errors(data, flight_data is Dictionary))
	found.append_array(_photo_errors(data.get("photos")))
	found.append_array(_loss_errors(data.get("losses")))
	return found


static func _rack_errors(data: Dictionary, is_out: bool) -> Array[String]:
	var found: Array[String] = []
	var rack: Variant = data.get("rack")
	var reorders: Variant = data.get("reorders")
	if not _is_count_up_to(rack, DroneRules.BAY_SIZE):
		found.append("'rack' is not a whole number from 0 to %d" % DroneRules.BAY_SIZE)
	if not reorders is Array:
		return found + ["'reorders' is not an array of ticks"]
	var reorder_list: Array = reorders
	if not reorder_list.all(func(tick: Variant) -> bool: return _is_count(tick)):
		found.append("'reorders' is not an array of ticks")
	if not found.is_empty():
		return found
	var rack_count: int = type_convert(rack, TYPE_INT)
	var total: int = rack_count + reorder_list.size() + (1 if is_out else 0)
	if total > DroneRules.BAY_SIZE:
		found.append("more than %d Drones in the bay, out and rebuilt" % DroneRules.BAY_SIZE)
	return found


static func _loss_errors(losses: Variant) -> Array[String]:
	if not losses is Dictionary:
		return ["'losses' is not an object"]
	var found: Array[String] = []
	var loss_dict: Dictionary = losses
	for world_id: Variant in loss_dict:
		var counts: Variant = loss_dict[world_id]
		var is_valid: bool = not str(world_id).is_empty() and counts is Dictionary
		if is_valid:
			var count_dict: Dictionary = counts
			for name: Variant in count_dict:
				if not ProbesState.CATEGORY_NAMES.has(name) or not _is_count(count_dict[name]):
					is_valid = false
		if not is_valid:
			found.append("'losses' entry '%s' is not category names and counts" % world_id)
	return found


static func _photo_errors(photos: Variant) -> Array[String]:
	if not photos is Array:
		return ["'photos' is not an array"]
	var found: Array[String] = []
	var photo_list: Array = photos
	for index: int in photo_list.size():
		var photo: Variant = photo_list[index]
		if not photo is Dictionary:
			found.append("photo %d is not an object" % index)
			continue
		var entry: Dictionary = photo
		var is_valid: bool = (
			entry.get("world_id") is String
			and not str(entry["world_id"]).is_empty()
			and PHOTO_KINDS.has(entry.get("kind"))
			and entry.get("target_id") is String
			and _is_count(entry.get("tick"))
		)
		if not is_valid:
			found.append("photo %d is not a world id, kind, target id and tick" % index)
	return found


static func _is_count_up_to(value: Variant, high: int) -> bool:
	if not _is_count(value):
		return false
	var number: float = value
	return number <= high


static func _is_count(value: Variant) -> bool:
	if not JsonLimits.is_exact_int(value):
		return false
	var number: float = value
	return number >= 0.0
