class_name ExpeditionsState
extends RefCounted
## Saved state of every team through the Ring (M10, docs/content/m10-many-teams.md section 5):
## one ExpeditionState per team out, at most one per world, plus what is base-wide: the next
## team number (T-1, T-2, ... for the whole game), the documents teams brought back and the
## mission order. Team slots are reused: a team that comes home is cleared to IDLE and stays as
## a free slot; only teams out are saved.
## Saved shape: {"teams": [ExpeditionState data, AWAY or MISSING], "next_number" (1 or more),
## "documents": [{"world_id", "kind", "target_id", "tick"}], "order": MissionOrder data}.
## Bible: docs/content/m10-many-teams.md section 5

## The number the next team sent gets.
var next_number: int = 1
## Documents teams brought back, oldest first.
var documents: Array[Dictionary] = []
## The mission order running or last ended (M4.9-12).
var order: MissionOrder = MissionOrder.new()
## Team slots: teams out and cleared (IDLE) slots kept for reuse.
var _slots: Array[ExpeditionState] = []


## The teams out (AWAY or MISSING), in team-number order.
func teams() -> Array[ExpeditionState]:
	var found: Array[ExpeditionState] = []
	for slot: ExpeditionState in _slots:
		if slot.is_out():
			found.append(slot)
	found.sort_custom(
		func(a: ExpeditionState, b: ExpeditionState) -> bool: return a.number < b.number
	)
	return found


## True while any team is out.
func any_out() -> bool:
	return _slots.any(func(slot: ExpeditionState) -> bool: return slot.is_out())


## The team out on [param world], or null.
func at_world(world: StringName) -> ExpeditionState:
	if world.is_empty():
		return null
	for slot: ExpeditionState in _slots:
		if slot.is_out() and slot.world_id == world:
			return slot
	return null


## True while a team is out on [param world].
func is_out_at(world: StringName) -> bool:
	return at_world(world) != null


## The team to show and talk to with the Ring on [param world]: the team out there, else the
## first team out, else a free (IDLE) slot. Never null.
func focus(world: StringName) -> ExpeditionState:
	var there: ExpeditionState = at_world(world)
	if there != null:
		return there
	var out: Array[ExpeditionState] = teams()
	if not out.is_empty():
		return out[0]
	return free_slot()


## A free (IDLE) slot for the next team, added when none is left.
func free_slot() -> ExpeditionState:
	for slot: ExpeditionState in _slots:
		if not slot.is_out():
			return slot
	var slot := ExpeditionState.new()
	_slots.append(slot)
	return slot


## The person ids of every team out.
func away_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for team: ExpeditionState in teams():
		ids.append_array(team.away_ids())
	return ids


## Gives the next team number and moves the counter on.
func take_number() -> int:
	next_number += 1
	return next_number - 1


## Records a document of [param kind] brought back from [param world] at [param tick].
func add_document(kind: String, world: StringName, target: StringName, tick: int) -> void:
	documents.append(
		{"world_id": String(world), "kind": kind, "target_id": String(target), "tick": tick}
	)


## Returns JSON-safe data: the teams out only.
func to_dict() -> Dictionary:
	var team_data: Array[Dictionary] = []
	for team: ExpeditionState in teams():
		team_data.append(team.to_dict())
	return {
		"teams": team_data,
		"next_number": next_number,
		"documents": documents.duplicate(true),
		"order": order.to_dict(),
	}


## Builds the state from saved [param data]. Call validate_dict() first.
static func from_dict(data: Dictionary) -> ExpeditionsState:
	var state := ExpeditionsState.new()
	var next: int = type_convert(data.get("next_number", 1), TYPE_INT)
	state.next_number = maxi(1, next)
	state.order = MissionOrder.from_dict(data.get("order"))
	for entry: Variant in _array_or_empty(data.get("teams")):
		if entry is Dictionary:
			var team_dict: Dictionary = entry
			state._slots.append(ExpeditionState.from_dict(team_dict))
	for entry: Variant in _array_or_empty(data.get("documents")):
		if entry is Dictionary:
			var entry_dict: Dictionary = entry
			state.documents.append(ExpeditionSaveChecks.document_from(entry_dict))
	return state


## Errors for saved [param data], empty when valid (ExpeditionsSaveChecks).
static func validate_dict(data: Dictionary) -> Array[String]:
	return ExpeditionsSaveChecks.errors(data)


static func _array_or_empty(value: Variant) -> Array:
	return value if value is Array else []
