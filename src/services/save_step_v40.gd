class_name SaveStepV40
extends RefCounted
## Save step v39 -> v40 (M12-04, docs/content/location-record.md section 5): the expeditions
## gain "trips", the pages of the Expedition history (none for trips made before). Pure.
## Bible: technical-architecture.md#save-system


## Returns [param data] (a whole save file at v39) with its state at v40; the input is not
## modified.
static func migrate(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var state: Variant = result.get("state")
	if not state is Dictionary:
		return result
	var state_dict: Dictionary = state
	var expeditions: Variant = state_dict.get("expeditions")
	if expeditions is Dictionary:
		var expeditions_dict: Dictionary = expeditions
		if not expeditions_dict.has("trips"):
			expeditions_dict["trips"] = []
	return result
