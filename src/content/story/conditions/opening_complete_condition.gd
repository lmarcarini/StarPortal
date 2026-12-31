class_name OpeningCompleteCondition
extends ConditionDef
## True once the liaison's first call has ended and the opening checklist (Power Plant on,
## Capacitor Bank built, Control Room staffed) has been completed; it stays true. With a
## [member line] set, true when that one line holds (the lines of the opening request). Read by
## ProgressConditions through OpeningChecklist, which keeps the three lines.
## Bible: docs/content/location-record.md section 1

## One OpeningChecklist line (&"plant", &"bank" or &"staff"); &"" for the whole checklist.
@export var line: StringName = &""


## Returns &"COND_OPENING_COMPLETE", or the line's CHECKLIST_* key when a line is set.
func reason_key() -> StringName:
	if line.is_empty():
		return &"COND_OPENING_COMPLETE"
	return StringName("CHECKLIST_" + String(line).to_upper())
