class_name DroneReadings
extends RefCounted
## What the Drone's summary card says after a flight (docs/content/location-record.md section 4,
## Steps 2 and 3): a headline for the outcome, then each threat category the photo shows
## something of, as it estimates it ("Environmental: Low–Moderate, from photo"; a loss over the
## world raises its estimate, DroneRules.estimate_after_losses). Categories the photo says
## nothing of are left out. Pure: reads the state, changes nothing; translates with the
## TranslationServer so it can stay static.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)

## Headline keys, indexed by DroneRules.Outcome.
const OUTCOME_KEYS: Array[StringName] = [&"DRONE_OUTCOME_OK", &"DRONE_OUTCOME_LOST"]


## The headline of a flight that ended with [param outcome] (a DroneRules.Outcome).
static func headline(outcome: int) -> String:
	return _tr(OUTCOME_KEYS[clampi(outcome, 0, OUTCOME_KEYS.size() - 1)])


## The photo's estimate of every category it shows something of, over [param world_id] of
## [param state], one line each.
static func lines(state: GameState, world_id: StringName) -> PackedStringArray:
	var result: PackedStringArray = []
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null:
		return result
	var cues: Array[PhotoCues.Cue] = PhotoCues.cues_of(facts)
	for estimate: PhotoCues.Estimate in PhotoCues.estimates(cues, false):
		var losses: int = state.probes.losses_of(world_id, estimate.category)
		var raised: PhotoCues.Estimate = DroneRules.estimate_after_losses(estimate, losses)
		if raised.is_known:
			result.append(estimate_line(raised))
	return result


## "Environmental: Low–Moderate, from photo", "Hostile: High, certain" or
## "Anomalous: unknown".
static func estimate_line(estimate: PhotoCues.Estimate) -> String:
	var category: String = _tr(ThreatRules.category_key(estimate.category))
	if not estimate.is_known:
		return _tr(&"DRONE_LINE_UNKNOWN").format({"category": category})
	var key: StringName = &"DRONE_LINE_CERTAIN" if estimate.is_certain else &"DRONE_LINE_PHOTO"
	var level: String = _tr(ThreatRules.level_key(estimate.low))
	if estimate.high != estimate.low:
		level = _tr(&"DRONE_LEVEL_RANGE").format(
			{"low": level, "high": _tr(ThreatRules.level_key(estimate.high))}
		)
	return _tr(key).format({"category": category, "level": level})


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
