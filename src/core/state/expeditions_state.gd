class_name ExpeditionsState
extends RefCounted
## Saved state of every team through the Ring (M10, docs/content/m10-many-teams.md section 5):
## one ExpeditionState per team out, at most one per world, plus what is base-wide: the next
## team number (T-1, T-2, ... for the whole game), the documents teams brought back and the
## mission order. Team slots are reused: a team that comes home is cleared to IDLE and stays as
## a free slot; only teams out are saved. While a system runs one team's rules it sets
## [member acting] (never saved), and every rule reading GameState.expedition reads that team.
## The Ring takes teams one at a time (M10-02): queue() puts teams in trouble first, then the
## earliest due; [member caller_number] is the team whose call is on the Ring.
## Saved shape: {"teams": [ExpeditionState data, AWAY or MISSING], "next_number" (1 or more),
## "caller" (the calling team's number, 0 for none; optional), "documents": [{"world_id",
## "kind", "target_id", "tick"}], "order": MissionOrder data, "trips": [TripPage data], the
## pages of the Expedition history, oldest first (M12-04, save v40)}.
## Bible: docs/content/m10-many-teams.md section 5

## The number the next team sent gets.
var next_number: int = 1
## The number of the team whose call waits on the Ring for an answer; 0 for none.
var caller_number: int = 0
## The team a system is running now (transient, never saved); null otherwise.
var acting: ExpeditionState = null
## Documents teams brought back, oldest first.
var documents: Array[Dictionary] = []
## One page per trip through the Ring, oldest first (M12-04): the Expedition history.
var trips: Array[TripPage] = []
## The mission order running or last ended (M4.9-12).
var order: MissionOrder = MissionOrder.new()
## The team marked to leave when everyone has reached the Gate Room (M16-07); saved only while
## active, as the optional "mustering".
var mustering: Mustering = Mustering.new()
## Team slots: teams out and cleared (IDLE) slots kept for reuse.
var _slots: Array[ExpeditionState] = []


## The teams out (AWAY or MISSING), in team-number order.
func teams() -> Array[ExpeditionState]:
	var found: Array[ExpeditionState] = []
	for slot: ExpeditionState in _slots:
		if slot.is_out():
			found.append(slot)
	if found.size() > 1:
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


## The team to show and talk to with the Ring on [param world]: the acting team while a system
## runs one, else the team out there, else the calling team, else the first team away in
## queue() (the one a MOTH relay reaches), else the first in queue(), else a free (IDLE) slot.
## Never null.
func focus(world: StringName) -> ExpeditionState:
	if acting != null:
		return acting
	var there: ExpeditionState = at_world(world)
	if there != null:
		return there
	if caller() != null:
		return caller()
	var out: Array[ExpeditionState] = queue()
	for team: ExpeditionState in out:
		if team.mode == ExpeditionState.Mode.AWAY:
			return team
	if not out.is_empty():
		return out[0]
	return free_slot()


## The team out with number [param number], or null.
func numbered(number: int) -> ExpeditionState:
	for team: ExpeditionState in teams():
		if team.number == number:
			return team
	return null


## The team whose call is on the Ring, or null.
func caller() -> ExpeditionState:
	return null if caller_number <= 0 else numbered(caller_number)


## The teams out in the order the Ring takes them (M10-02): teams in trouble first, by the
## check-in they missed, then teams away by the check-in due next; team number on a tie.
func queue() -> Array[ExpeditionState]:
	var found: Array[ExpeditionState] = teams()
	found.sort_custom(_before)
	return found


## The team in trouble the rescue alert is about (M10-04): the one on [param world] when it is
## missing, else the first missing team in queue() (the earliest miss); null with none.
func rescue_team(world: StringName) -> ExpeditionState:
	var there: ExpeditionState = at_world(world)
	if there != null and there.mode == ExpeditionState.Mode.MISSING:
		return there
	for team: ExpeditionState in queue():
		if team.mode == ExpeditionState.Mode.MISSING:
			return team
	return null


## The first team in queue() asking to call the base, or null.
func next_caller() -> ExpeditionState:
	for team: ExpeditionState in queue():
		if team.calling:
			return team
	return null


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
	if not any_out():
		return ids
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
	var data: Dictionary = {
		"teams": team_data,
		"next_number": next_number,
		"caller": caller_number,
		"documents": documents.duplicate(true),
		"order": order.to_dict(),
		"trips": trips.map(func(page: TripPage) -> Dictionary: return page.to_dict()),
	}
	if mustering.is_active():
		data["mustering"] = mustering.to_dict()
	return data


## Builds the state from saved [param data]. Call validate_dict() first.
static func from_dict(data: Dictionary) -> ExpeditionsState:
	var state := ExpeditionsState.new()
	var next: int = type_convert(data.get("next_number", 1), TYPE_INT)
	state.next_number = maxi(1, next)
	var calling: int = type_convert(data.get("caller", 0), TYPE_INT)
	state.caller_number = maxi(0, calling)
	state.order = MissionOrder.from_dict(data.get("order"))
	state.mustering = Mustering.from_dict(data.get("mustering"))
	for entry: Variant in _array_or_empty(data.get("trips")):
		if entry is Dictionary:
			var page_dict: Dictionary = entry
			state.trips.append(TripPage.from_dict(page_dict))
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


static func _before(a: ExpeditionState, b: ExpeditionState) -> bool:
	var a_missing: bool = a.mode == ExpeditionState.Mode.MISSING
	var b_missing: bool = b.mode == ExpeditionState.Mode.MISSING
	if a_missing != b_missing:
		return a_missing
	var a_tick: int = a.missed_tick if a_missing else a.next_day_end_tick()
	var b_tick: int = b.missed_tick if b_missing else b.next_day_end_tick()
	if a_tick != b_tick:
		return a_tick < b_tick
	return a.number < b.number


static func _array_or_empty(value: Variant) -> Array:
	return value if value is Array else []
