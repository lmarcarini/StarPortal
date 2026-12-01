class_name SaveStepV34
extends RefCounted
## Save step v33 -> v34 (M11-02, docs/content/location-record.md section 9): the worlds section
## gains "names", the player's names for worlds, empty. Report entries keep their saved fact
## names and confidences; the new record facts start unknown. Pure.
## Bible: technical-architecture.md#save-system


## Returns [param data] (a whole save file at v33) with its state at v34; the input is not
## modified.
static func migrate(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var state: Variant = result.get("state")
	if not state is Dictionary:
		return result
	var state_dict: Dictionary = state
	var worlds: Variant = state_dict.get("worlds")
	if not worlds is Dictionary:
		return result
	var worlds_dict: Dictionary = worlds
	if not worlds_dict.has("names"):
		worlds_dict["names"] = {}
	return result
