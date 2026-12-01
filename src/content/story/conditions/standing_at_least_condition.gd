class_name StandingAtLeastCondition
extends ConditionDef
## True when the faction's alignment is at least [member step] (Hostile 0 .. Allied 4); for the
## Committee, when Committee Confidence is at least [member amount] whole points.
## Bible: docs/content/location-record.md section 7; docs/content/m4-core-systems.md section 1

## Faction id.
@export var faction: StringName = &""
## Lowest alignment step (FactionRules.Attitude); not used for the Committee.
@export_enum("Hostile", "Unfriendly", "Neutral", "Friendly", "Allied") var step: int = 2
## Lowest Committee Confidence, in whole points; used only for the Committee.
@export var amount: int = 0


## Returns &"COND_STANDING_AT_LEAST".
func reason_key() -> StringName:
	return &"COND_STANDING_AT_LEAST"


## Returns the faction id.
func get_references() -> Array[StringName]:
	return [faction]
