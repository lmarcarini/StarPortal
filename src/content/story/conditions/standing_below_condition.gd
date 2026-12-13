class_name StandingBelowCondition
extends ConditionDef
## True when the faction's alignment is below [member step] (Hostile 0 .. Allied 4).
## Bible: docs/content/location-record.md section 7; docs/content/m4-core-systems.md section 1

## Faction id.
@export var faction: StringName = &""
## The alignment step it must be below (FactionRules.Attitude).
@export_enum("Hostile", "Unfriendly", "Neutral", "Friendly", "Allied") var step: int = 2


## Returns &"COND_STANDING_BELOW".
func reason_key() -> StringName:
	return &"COND_STANDING_BELOW"


## Returns the faction id.
func get_references() -> Array[StringName]:
	return [faction]
