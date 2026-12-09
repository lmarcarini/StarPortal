class_name OpeningCompleteCondition
extends ConditionDef
## True once the liaison's first call has ended and the opening checklist (Power Plant on,
## Capacitor Bank built, Control Room staffed) holds. Read by ProgressConditions through
## OpeningChecklist, which keeps the three lines.
## Bible: docs/content/location-record.md section 1


## Returns &"COND_OPENING_COMPLETE".
func reason_key() -> StringName:
	return &"COND_OPENING_COMPLETE"
