class_name WorldLoreDef
extends Resource
## One lore finding of an authored world: a line of the world's past that the location record shows
## under the Analyst's findings once a team of the right profession, a purpose or the Drone has
## uncovered it, and that pays as a historical discovery when reported. Embedded in its WorldDef,
## not a file of its own. The mechanism is general: any world may list several entries, and later
## content (the traveller's marks) reads which ones are known.
## Bible: docs/content/act1-locations.md section 4 (Lore, found by); location-record.md section 5

## Stable id, unique within its world, e.g. &"lore".
@export var id: StringName = &""
## Translation key of the finding's text. It never names another location.
@export var text_key: StringName = &""
## Role ids (StartingStaff) whose member on a returning team uncovers it.
@export var roles: Array[StringName] = []
## ExpeditionState.Purpose values (as ints) whose expedition uncovers it, whoever is on the team.
@export var purposes: Array[int] = []
## True when a Drone flight over the world uncovers it.
@export var by_drone: bool = false


## True when something can uncover this finding.
func has_finder() -> bool:
	return by_drone or not roles.is_empty() or not purposes.is_empty()
