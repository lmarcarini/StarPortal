class_name KitDef
extends DefBase
## Definition of a kit (docs/content/act1-locations.md section 3): gear that fits a whole team
## for one condition. A kit is researched in Engineering (a project with a DevelopKitEffect) and
## developed once; from then on every team can take one in its loadout. It covers the band
## [member band] of each condition in [member covers]: with it an Extreme band counts as Harsh
## and a Harsh band as Normal (ConditionRules.effective_band). Read only at runtime.
## Bible: docs/content/act1-locations.md section 3 (the loadout)

## The conditions of a location (act1-locations.md section 3). TERRAIN is the Ring site.
enum Condition { COLD, HEAT, AIR, RADIATION, TERRAIN, BIOHAZARD }
## How bad a condition is, mildest first. NORMAL has no effect; HARSH adds a difficulty to that
## category's checks; EXTREME stops a team from working there; BEYOND only the Drone can reach.
enum Band { NORMAL, HARSH, EXTREME, BEYOND }

## Highest kit tier.
const MAX_TIER: int = 3

## Translation key of the kit's name ("Cold-weather gear").
@export var name_key: StringName = &""
## The conditions the kit covers, each at most once (Sealed suits covers air and biohazard).
@export var covers: Array[Condition] = []
## The band of those conditions it covers: HARSH or EXTREME.
@export var band: Band = Band.HARSH
## Tier 1 to MAX_TIER, as the research project that develops it.
@export var tier: int = 1
## Id of the kit that must be developed first, or &"" for none.
@export var needs_kit: StringName = &""


## The kit it needs, when set.
func get_references() -> Array[StringName]:
	if needs_kit.is_empty():
		return []
	return [needs_kit]


## Problems of this kit: no name key, no condition or one listed twice, a band other than
## Harsh or Extreme, a tier outside 1..MAX_TIER, or a needed kit that is this one or not a kit.
func get_content_errors(defs: Dictionary[StringName, DefBase]) -> Array[String]:
	var errors: Array[String] = []
	if name_key.is_empty():
		errors.append("needs a name key")
	var seen: Dictionary[int, bool] = {}
	for condition: Condition in covers:
		if seen.has(condition):
			errors.append("covers condition %d twice" % condition)
		seen[condition] = true
	if covers.is_empty():
		errors.append("covers no condition")
	if band != Band.HARSH and band != Band.EXTREME:
		errors.append("covers band %d; a kit covers Harsh or Extreme" % band)
	if tier < 1 or tier > MAX_TIER:
		errors.append("needs tier 1 to %d" % MAX_TIER)
	var other: DefBase = defs.get(needs_kit)
	if needs_kit == id or (other != null and not other is KitDef):
		errors.append("needs '%s', which is not another kit" % needs_kit)
	return errors
