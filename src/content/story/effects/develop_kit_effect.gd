class_name DevelopKitEffect
extends EffectDef
## Develops a kit: from then on every team can take it (ResearchState.kits). A kit is developed
## once and never used up.
## Bible: docs/content/act1-locations.md section 3 (kits)

## Kit id (a KitDef).
@export var kit: StringName = &""


## Returns the kit id.
func get_references() -> Array[StringName]:
	return [kit]
