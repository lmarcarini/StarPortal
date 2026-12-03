class_name ProbesState
extends RefCounted
## Saved state of the Drone (M11-04, which replaced the pole camera, the sample canister and the
## MOTH): the flight out, the Drones in the bay and being rebuilt, the photos the flights took,
## and the losses each world's record shows ("Drone lost: cause unknown"), counted by the
## category each loss pointed at (DroneRules.likeliest_category).
## Saved shape: {"flight": DroneFlight data or null, "rack", "reorders": [arrival ticks],
## "photos": [{"world_id", "kind": "wide", "sky" or "close_look", "target_id", "tick"}],
## "losses": {world id: {category name: count}}}.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3); m3-beyond-the-ring.md
## section 9 (saves)

## Saved names of the threat categories, indexed by ThreatRules.Category value.
const CATEGORY_NAMES: Array[String] = [
	"environmental",
	"biological",
	"hostile",
	"technological",
	"anomalous",
	"inhabitants",
	"operational",
]

## The Drone out, or null.
var flight: DroneFlight = null
## Drones in the bay, ready to fly: a new game's Drone waits in the starting base's bay.
var rack: int = DroneRules.BAY_SIZE
## Arrival ticks of the Drones being rebuilt, earliest first.
var reorders: Array[int] = []
## Photos the flights took, oldest first: {"world_id", "kind", "target_id", "tick"}.
var photos: Array[Dictionary] = []
## Drones lost over each world, by the category each loss pointed at.
var losses: Dictionary[StringName, Dictionary] = {}


## True while the Drone is out.
func is_flight_out() -> bool:
	return flight != null


## Records a photo of [param kind] ("wide", "sky" or "close_look") of [param world_id], of
## [param target_id] for a close look, taken at [param tick].
func add_photo(world_id: StringName, kind: String, target_id: StringName, tick: int) -> void:
	photos.append(
		{"world_id": String(world_id), "kind": kind, "target_id": String(target_id), "tick": tick}
	)


## True when a photo of [param kind] of [param world_id] was taken.
func has_photo(world_id: StringName, kind: String) -> bool:
	for photo: Dictionary in photos:
		if photo["world_id"] == String(world_id) and photo["kind"] == kind:
			return true
	return false


## Counts a Drone lost over [param world_id], pointing at [param category].
func add_loss(world_id: StringName, category: ThreatRules.Category) -> void:
	var counts: Dictionary = losses.get(world_id, {})
	counts[category as int] = type_convert(counts.get(category as int, 0), TYPE_INT) + 1
	losses[world_id] = counts


## Drones lost over [param world_id] that pointed at [param category].
func losses_of(world_id: StringName, category: ThreatRules.Category) -> int:
	var counts: Dictionary = losses.get(world_id, {})
	return type_convert(counts.get(category as int, 0), TYPE_INT)


## Drones lost over [param world_id], whatever they pointed at.
func total_losses(world_id: StringName) -> int:
	var total: int = 0
	var counts: Dictionary = losses.get(world_id, {})
	for count: Variant in counts.values():
		total += type_convert(count, TYPE_INT)
	return total


## Returns JSON-safe data.
func to_dict() -> Dictionary:
	var loss_data: Dictionary = {}
	for world_id: StringName in losses:
		var counts: Dictionary = {}
		for category: int in losses[world_id]:
			counts[CATEGORY_NAMES[category]] = losses[world_id][category]
		loss_data[String(world_id)] = counts
	return {
		"flight": flight.to_dict() if flight != null else null,
		"rack": rack,
		"reorders": reorders.duplicate(),
		"photos": photos.duplicate(true),
		"losses": loss_data,
	}


## Builds the probes from saved [param data]. Call validate_dict() first for untrusted data.
static func from_dict(data: Dictionary) -> ProbesState:
	var probes := ProbesState.new()
	var flight_data: Variant = data.get("flight")
	if flight_data is Dictionary:
		var flight_dict: Dictionary = flight_data
		probes.flight = DroneFlight.from_dict(flight_dict)
	probes.rack = type_convert(data.get("rack", DroneRules.BAY_SIZE), TYPE_INT)
	for tick: Variant in _array_or_empty(data.get("reorders")):
		probes.reorders.append(type_convert(tick, TYPE_INT))
	for photo: Variant in _array_or_empty(data.get("photos")):
		if photo is Dictionary:
			var photo_dict: Dictionary = photo
			probes.photos.append(_photo_from(photo_dict))
	var loss_data: Variant = data.get("losses", {})
	if loss_data is Dictionary:
		var loss_dict: Dictionary = loss_data
		for world_id: Variant in loss_dict:
			probes.losses[StringName(str(world_id))] = _counts_from(loss_dict[world_id])
	return probes


## Errors for saved [param data], empty when valid (ProbesSaveChecks).
static func validate_dict(data: Dictionary) -> Array[String]:
	return ProbesSaveChecks.errors(data)


static func _counts_from(value: Variant) -> Dictionary:
	var counts: Dictionary = {}
	if not value is Dictionary:
		return counts
	var named: Dictionary = value
	for name: Variant in named:
		var category: int = CATEGORY_NAMES.find(str(name))
		if category >= 0:
			counts[category] = type_convert(named[name], TYPE_INT)
	return counts


static func _photo_from(data: Dictionary) -> Dictionary:
	return {
		"world_id": str(data.get("world_id", "")),
		"kind": str(data.get("kind", "")),
		"target_id": str(data.get("target_id", "")),
		"tick": type_convert(data.get("tick", 0), TYPE_INT),
	}


static func _array_or_empty(value: Variant) -> Array:
	if value is Array:
		var array: Array = value
		return array
	return []
