class_name SaveStepV39
extends RefCounted
## Save step v38 -> v39 (M12-02, docs/content/location-record.md sections 1 and 4): the
## soldier-led purpose "military" becomes "survey" on the teams out; the blind flag of M4c-22
## goes from every team; O11 Survival training is retired, so it leaves the research lists, the
## benches and the flags. (Log lines keep "military": PurposeRules.from_name reads it as the
## Survey.) Pure.
## Bible: technical-architecture.md#save-system

## The retired research project and its flag.
const RETIRED: String = "survival_training"


## Returns [param data] (a whole save file at v38) with its state at v39; the input is not
## modified.
static func migrate(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var state: Variant = result.get("state")
	if not state is Dictionary:
		return result
	var state_dict: Dictionary = state
	_teams(state_dict.get("expeditions"))
	_research(state_dict.get("research"))
	var flags: Variant = state_dict.get("flags")
	if flags is Dictionary:
		var flag_dict: Dictionary = flags
		flag_dict.erase(RETIRED)
	return result


static func _teams(expeditions: Variant) -> void:
	if not expeditions is Dictionary:
		return
	var expeditions_dict: Dictionary = expeditions
	var teams: Variant = expeditions_dict.get("teams")
	if not teams is Array:
		return
	var team_list: Array = teams
	for team: Variant in team_list:
		if not team is Dictionary:
			continue
		var team_dict: Dictionary = team
		team_dict.erase("blind")
		if team_dict.get("purpose") == "military":
			team_dict["purpose"] = "survey"


static func _research(research: Variant) -> void:
	if not research is Dictionary:
		return
	var research_dict: Dictionary = research
	for key: String in ["done", "revealed", "opened"]:
		var list: Variant = research_dict.get(key)
		if list is Array:
			var ids: Array = list
			ids.erase(RETIRED)
	var benches: Variant = research_dict.get("benches")
	if not benches is Dictionary:
		return
	var bench_map: Dictionary = benches
	for bench: Variant in bench_map.values():
		if not bench is Dictionary:
			continue
		var bench_dict: Dictionary = bench
		var queue: Variant = bench_dict.get("queue")
		if queue is Array:
			var queued: Array = queue
			queued.erase(RETIRED)
		if bench_dict.get("active") == RETIRED:
			bench_dict["active"] = ""
			bench_dict["ticks_done"] = 0
