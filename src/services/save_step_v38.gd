class_name SaveStepV38
extends RefCounted
## Save step v37 -> v38 (M11-07, docs/content/location-record.md section 6): the worlds gain
## "reported", what each world's reports to the government were paid for (nothing yet). Pure.
## Bible: technical-architecture.md#save-system


## Returns [param data] (a whole save file at v37) with its state at v38; the input is not
## modified.
static func migrate(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var state: Variant = result.get("state")
	if not state is Dictionary:
		return result
	var state_dict: Dictionary = state
	var worlds: Variant = state_dict.get("worlds")
	if worlds is Dictionary:
		var worlds_dict: Dictionary = worlds
		if not worlds_dict.has("reported"):
			worlds_dict["reported"] = {}
	return result
