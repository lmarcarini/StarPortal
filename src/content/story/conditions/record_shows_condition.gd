class_name RecordShowsCondition
extends ConditionDef
## True when some world record shows any of [member conditions] at [member band] or worse (up
## to Extreme): the fact behind the condition is known, at least Estimated, and its band is that
## bad (ConditionRules.record_shows). The "Shows when" of the kit projects (Sealed suits shows on
## toxic or missing air or on a severe biohazard).
## Bible: docs/content/act1-locations.md section 3 (kits: "A record shows Harsh cold")

## The conditions, any of which the record must show.
@export var conditions: Array[KitDef.Condition] = []
## The least band it must show: HARSH or EXTREME.
@export var band: KitDef.Band = KitDef.Band.HARSH


## Returns &"COND_RECORD_SHOWS".
func reason_key() -> StringName:
	return &"COND_RECORD_SHOWS"
