class_name DocumentHeldCondition
extends ConditionDef
## True when the Archive holds at least one of [member documents], read or not. The "Shows when"
## of a project that several papers can start, whichever the player finds first.
## Bible: docs/content/first-contact.md section 3 (step 1, the old writing)

## Ids of the DocumentDefs, any of which will do.
@export var documents: Array[StringName] = []


## Returns &"COND_DOCUMENT_HELD".
func reason_key() -> StringName:
	return &"COND_DOCUMENT_HELD"


## Returns the documents' ids.
func get_references() -> Array[StringName]:
	return documents.duplicate()
