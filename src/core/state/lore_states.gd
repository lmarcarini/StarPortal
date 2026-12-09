class_name LoreStates
extends RefCounted
## Saved state of the lore findings a world's record holds: which entries (WorldLoreDef ids) a
## team or the Drone has uncovered, by what and when. A finding is only ever added. Kept in the
## saved world state, never on the shared WorldLoreDef. Optional in saves (missing means none).
## Saved shape: {world id: {lore id: {"source": source id, "tick": tick}}}.
## Bible: docs/content/act1-locations.md section 4 (Lore, found by)


## One uncovered finding.
class Found:
	extends RefCounted
	## What uncovered it: a role id, &"drone" or &"team" (a purpose).
	var source: StringName = &""
	## The tick it was uncovered.
	var tick: int = 0


## By world id: {lore id (StringName): Found}.
var by_world: Dictionary[StringName, Dictionary] = {}


## True when [param lore_id] of [param world_id] has been uncovered.
func is_known(world_id: StringName, lore_id: StringName) -> bool:
	return get_found(world_id, lore_id) != null


## The record of [param lore_id] on [param world_id], or null when it is not known.
func get_found(world_id: StringName, lore_id: StringName) -> Found:
	var entries: Dictionary = by_world.get(world_id, {})
	return entries.get(lore_id)


## The ids uncovered on [param world_id], in the order found.
func known_ids(world_id: StringName) -> Array[StringName]:
	var ids: Array[StringName] = []
	var entries: Dictionary = by_world.get(world_id, {})
	for lore_id: StringName in entries:
		ids.append(lore_id)
	return ids


## Adds [param lore_id] on [param world_id], uncovered by [param source] at [param tick]; false,
## changing nothing, when it is already known. Call through LoreRules.reveal().
func add(world_id: StringName, lore_id: StringName, source: StringName, tick: int) -> bool:
	if world_id.is_empty() or lore_id.is_empty() or is_known(world_id, lore_id):
		return false
	var found := Found.new()
	found.source = source
	found.tick = tick
	if not by_world.has(world_id):
		by_world[world_id] = {}
	by_world[world_id][lore_id] = found
	return true


## Returns JSON-safe data.
func to_dict() -> Dictionary:
	var data: Dictionary = {}
	for world_id: StringName in by_world:
		var entries: Dictionary = {}
		for lore_id: StringName in by_world[world_id]:
			var found: Found = by_world[world_id][lore_id]
			entries[String(lore_id)] = {"source": String(found.source), "tick": found.tick}
		data[String(world_id)] = entries
	return data


## Builds the states from saved [param data]; unreadable entries are dropped.
static func from_dict(data: Variant) -> LoreStates:
	var states := LoreStates.new()
	if not data is Dictionary:
		return states
	var worlds: Dictionary = data
	for world_id: Variant in worlds:
		if not worlds[world_id] is Dictionary:
			continue
		var entries: Dictionary = worlds[world_id]
		for lore_id: Variant in entries:
			var item: Variant = entries[lore_id]
			if not item is Dictionary:
				continue
			var fields: Dictionary = item
			var tick: int = type_convert(fields.get("tick", 0), TYPE_INT)
			states.add(
				StringName(str(world_id)),
				StringName(str(lore_id)),
				StringName(str(fields.get("source", ""))),
				tick
			)
	return states


## Errors for saved [param data], empty when valid: world and lore ids non-empty, each entry an
## object with a text "source" and a whole-number "tick" of 0 or more.
static func validate_dict(data: Variant) -> Array[String]:
	if not data is Dictionary:
		return ["'lore' is not an object"]
	var errors: Array[String] = []
	var worlds: Dictionary = data
	for world_id: Variant in worlds:
		if str(world_id).is_empty() or not worlds[world_id] is Dictionary:
			errors.append("lore of '%s' is not an object of a world id" % world_id)
			continue
		var entries: Dictionary = worlds[world_id]
		for lore_id: Variant in entries:
			if str(lore_id).is_empty() or not _is_valid(entries[lore_id]):
				errors.append("lore %s/%s is not {source, tick}" % [world_id, lore_id])
	return errors


static func _is_valid(item: Variant) -> bool:
	if not item is Dictionary:
		return false
	var fields: Dictionary = item
	var tick: Variant = fields.get("tick")
	return fields.get("source") is String and (tick is int or tick is float) and tick >= 0
