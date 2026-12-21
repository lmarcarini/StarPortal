class_name SaveStepV41
extends RefCounted
## Save step v40 -> v41 (owner decision 2026-12-21, docs/content/m3-beyond-the-ring.md section 4):
## the Directorate no longer lends soldiers. People lose "lent" and the staff loses "lent_due", so
## a soldier lent in an older save stays as an ordinary one (with a bed, and no replacement when
## lost); their Log lines read as arrivals. Pure.
## Bible: technical-architecture.md#save-system


## Returns [param data] (a whole save file at v40) with its state at v41; the input is not
## modified.
static func migrate(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var state: Variant = result.get("state")
	if not state is Dictionary:
		return result
	var state_dict: Dictionary = state
	_drop_lending(state_dict.get("staff"))
	_rename_log_lines(state_dict.get("operations_log"))
	return result


static func _drop_lending(staff: Variant) -> void:
	if not staff is Dictionary:
		return
	var staff_dict: Dictionary = staff
	staff_dict.erase("lent_due")
	for person: Variant in _entries(staff_dict.get("people")):
		if person is Dictionary:
			var person_dict: Dictionary = person
			person_dict.erase("lent")


static func _rename_log_lines(operations_log: Variant) -> void:
	if not operations_log is Dictionary:
		return
	var log_dict: Dictionary = operations_log
	for entry: Variant in _entries(log_dict.get("entries")):
		if not entry is Dictionary:
			continue
		var entry_dict: Dictionary = entry
		var args: Variant = entry_dict.get("args")
		if entry_dict.get("kind") != "staff" or not args is Dictionary:
			continue
		var args_dict: Dictionary = args
		if args_dict.get("reason") == "lent":
			args_dict["reason"] = "arrived"


static func _entries(value: Variant) -> Array:
	if value is Array:
		return value
	return []
