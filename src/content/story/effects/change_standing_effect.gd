class_name ChangeStandingEffect
extends EffectDef
## Moves a faction's alignment by [member delta] steps (a story choice; each step is one move
## and one wire card); for the Committee it moves Confidence by [member delta] whole points.
## Bible: docs/content/location-record.md section 7; docs/content/m4-core-systems.md section 1

## Faction id.
@export var faction: StringName = &""
## Steps of alignment (Confidence points for the Committee).
@export var delta: int = 0


## Returns the faction id.
func get_references() -> Array[StringName]:
	return [faction]
