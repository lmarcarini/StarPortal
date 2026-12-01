class_name SaveStepV36
extends RefCounted
## Save step v35 -> v36 (M13-01, docs/content/act1-locations.md section 3): research gains
## "kits", the kits developed (none yet), and every team out gains "loadout", the kits it
## carries (none: no team left with any). Pure.
## Bible: technical-architecture.md#save-system


## Returns [param data] (a whole save file at v35) with its state at v36; the input is not
## modified.
static func migrate(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var state: Dictionary = _dict(result.get("state"))
	var research: Dictionary = _dict(state.get("research"))
	if state.has("research") and not research.has("kits"):
		research["kits"] = []
	var expeditions: Dictionary = _dict(state.get("expeditions"))
	var teams: Variant = expeditions.get("teams")
	if not teams is Array:
		return result
	var team_list: Array = teams
	for team: Variant in team_list:
		var entry: Dictionary = _dict(team)
		if team is Dictionary and not entry.has("loadout"):
			entry["loadout"] = []
	return result


## [param value] when it is a dictionary (the same object), else a new empty one.
static func _dict(value: Variant) -> Dictionary:
	if value is Dictionary:
		var found: Dictionary = value
		return found
	return {}
