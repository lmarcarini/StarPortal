class_name SaveStepV33
extends RefCounted
## Save step v32 -> v33 (M10-01, docs/content/m10-many-teams.md section 5): the one
## "expedition" becomes "expeditions". A team out (away or missing) becomes the only entry of
## "teams" with number 1; its "documents" and mission "order" move up to the new section. Pure.
## Bible: technical-architecture.md#save-system


## Returns [param data] (a whole save file at v32) with its state at v33; the input is not
## modified.
static func migrate(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var state: Variant = result.get("state")
	if not state is Dictionary:
		return result
	var state_dict: Dictionary = state
	var old: Variant = state_dict.get("expedition", {})
	var old_dict: Dictionary = old if old is Dictionary else {}
	state_dict.erase("expedition")
	state_dict["expeditions"] = expeditions_from(old_dict)
	return result


## The v33 "expeditions" section built from a v32 [param expedition] section.
static func expeditions_from(expedition: Dictionary) -> Dictionary:
	var team: Dictionary = expedition.duplicate(true)
	var documents: Variant = team.get("documents", [])
	var order: Variant = team.get("order", {})
	team.erase("documents")
	team.erase("order")
	var mode: String = str(team.get("mode", "idle"))
	var is_out: bool = mode == "away" or mode == "missing"
	var teams: Array = []
	if is_out:
		team["number"] = 1
		teams.append(team)
	return {
		"teams": teams,
		"next_number": 2 if is_out else 1,
		"caller": 1 if is_out else 0,
		"documents": documents if documents is Array else [],
		"order": order if order is Dictionary else {},
	}
