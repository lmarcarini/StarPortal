class_name SaveStepV42
extends RefCounted
## Save step v41 -> v42 (owner decision 2026-12-22, docs/content/interface-reference.md
## section 10): the world dossiers are gone from the documents, since a location's folder holds
## what is known of it. The Archive drops the four it could hold, and the Log their "Received"
## lines. Pure.
## Bible: technical-architecture.md#save-system

## The ids of the documents that no longer exist.
const RETIRED: Array[String] = [
	"doc_sill_dossier",
	"doc_lintel_dossier",
	"doc_milestone_dossier",
	"doc_stillwater_dossier",
]


## Returns [param data] (a whole save file at v41) with its state at v42; the input is not
## modified.
static func migrate(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var state: Variant = result.get("state")
	if not state is Dictionary:
		return result
	var state_dict: Dictionary = state
	_drop_documents(state_dict.get("archive"))
	_drop_log_lines(state_dict.get("operations_log"))
	return result


static func _drop_documents(archive: Variant) -> void:
	if not archive is Dictionary:
		return
	var archive_dict: Dictionary = archive
	var received: Variant = archive_dict.get("received")
	if received is Array:
		var ids: Array = received
		archive_dict["received"] = ids.filter(func(id: Variant) -> bool: return not id in RETIRED)
	for key: String in ["read", "received_tick"]:
		var by_id: Variant = archive_dict.get(key)
		if by_id is Dictionary:
			var by_id_dict: Dictionary = by_id
			for id: String in RETIRED:
				by_id_dict.erase(id)


static func _drop_log_lines(operations_log: Variant) -> void:
	if not operations_log is Dictionary:
		return
	var log_dict: Dictionary = operations_log
	var entries: Variant = log_dict.get("entries")
	if entries is Array:
		var lines: Array = entries
		log_dict["entries"] = lines.filter(
			func(entry: Variant) -> bool: return not _is_retired(entry)
		)


static func _is_retired(entry: Variant) -> bool:
	if not entry is Dictionary:
		return false
	var entry_dict: Dictionary = entry
	var args: Variant = entry_dict.get("args")
	if entry_dict.get("kind") != "document" or not args is Dictionary:
		return false
	var args_dict: Dictionary = args
	return args_dict.get("document_id") in RETIRED
