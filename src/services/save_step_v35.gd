class_name SaveStepV35
extends RefCounted
## Save step v34 -> v35 (M12-05, docs/content/location-record.md section 7): the factions'
## standing numbers become saved alignment steps, mapped with the attitude bands the game used
## until v34, so a loaded game keeps the attitude it showed. The old causes were point changes,
## so they are dropped; a faction a team already made contact with counts as having spent its
## Receptive step ("contact_gained"). A "standing" that is not an object is left in place
## (with no "alignment"), so the validator rejects the file as v34's would have. Pure.
## Bible: technical-architecture.md#save-system

## Lowest standing of Unfriendly, Neutral, Friendly and Allied up to v34 (then FactionRules.BANDS).
const BANDS: Array[int] = [-49, -9, 25, 60]
## Cause key of a team's Contact trip up to v34.
const CONTACT_CAUSE: String = "CAUSE_TEAM_CONTACT"


## Returns [param data] (a whole save file at v34) with its state at v35; the input is not
## modified.
static func migrate(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var state: Variant = result.get("state")
	if not state is Dictionary:
		return result
	var state_dict: Dictionary = state
	var factions: Variant = state_dict.get("factions")
	if not factions is Dictionary:
		return result
	var section: Dictionary = factions
	if section.has("standing"):
		var standing: Variant = section["standing"]
		if not standing is Dictionary:
			return result
		var steps: Dictionary = {}
		for faction: Variant in standing:
			steps[faction] = step_of(standing[faction])
		section.erase("standing")
		section["alignment"] = steps
		section["contact_gained"] = _contacted(section.get("causes"))
		section["causes"] = {}
	if not section.has("alignment"):
		section["alignment"] = {}
	if not section.has("contact_gained"):
		section["contact_gained"] = []
	return result


## The step (FactionRules.Attitude) of a v34 [param standing]: Hostile up to −50, Unfriendly
## −49..−10, Neutral −9..24, Friendly 25..59, Allied 60 and up. A value that is not a number
## stays as it is, for the validator to reject.
static func step_of(standing: Variant) -> Variant:
	if not (standing is int or standing is float):
		return standing
	var value: float = standing
	var step: int = 0
	for band: int in BANDS:
		if value >= band:
			step += 1
	return step


static func _contacted(causes: Variant) -> Array:
	var found: Array = []
	if not causes is Dictionary:
		return found
	var by_faction: Dictionary = causes
	for faction: Variant in by_faction:
		if not by_faction[faction] is Array:
			continue
		for cause: Variant in by_faction[faction]:
			if not cause is Dictionary:
				continue
			var entry: Dictionary = cause
			if str(entry.get("key", "")) == CONTACT_CAUSE:
				found.append(str(faction))
				break
	found.sort()
	return found
