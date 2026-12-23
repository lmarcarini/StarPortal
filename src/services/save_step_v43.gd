class_name SaveStepV43
extends RefCounted
## Save step v42 -> v43 (owner request 2026-12-23): the gate gains "strain", what has passed
## through the open wormhole (InstabilityRules); 0 for a wormhole opened before. Pure.
## Bible: technical-architecture.md#save-system


## Returns [param data] (a whole save file at v42) with its state at v43; the input is not
## modified.
static func migrate(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var state: Variant = result.get("state")
	if not state is Dictionary:
		return result
	var state_dict: Dictionary = state
	var gate: Variant = state_dict.get("gate")
	if gate is Dictionary:
		var gate_dict: Dictionary = gate
		if not gate_dict.has("strain"):
			gate_dict["strain"] = 0
	return result
