class_name FieldTrainingCondition
extends ConditionDef
## One line of the field training, the optional requests of the liaison's third call: a trip of
## one purpose made, an object found, an object brought home. Read by ProgressConditions through
## FieldTraining, which keeps the lines (owner, 2026-12-21).
## Bible: docs/content/location-record.md section 1

## One of FieldTraining.LINES.
@export var line: StringName = &""


## Returns the line's TRAINING_* key.
func reason_key() -> StringName:
	return StringName("TRAINING_" + String(line).to_upper())
