class_name RecordThreats
extends RefCounted
## The record's Threat assessment: each category's level as the base knows it, and the world's
## classification. Unknown shows "—"; Estimated the photo's range ("Low–Moderate (from photo)",
## raised by any Drone lost there, DroneRules.estimate_after_losses), or "unclear" when only a
## module's hint set it; Measured and Confirmed the real level; Confirmed adds the reasons the
## team learnt it by (else the category's own reasons, ThreatRules.assess). The classification
## is Green, Amber or Red from the highest level known (an estimate counts at its top), or
## Unclassified while nothing is known. Translated with the TranslationServer so it stays static.
## Bible: docs/content/location-record.md section 3 (threat categories), section 4 (Step 2:
## estimates) and section 5 (Threat assessment; Classification)

## Classification keys, indexed by ThreatRules.Level (None and Low are Green).
const CLASS_KEYS: Array[StringName] = [
	&"RECORD_CLASS_GREEN", &"RECORD_CLASS_GREEN", &"RECORD_CLASS_AMBER", &"RECORD_CLASS_RED"
]
## Shown while no category is known.
const UNCLASSIFIED_KEY: StringName = &"RECORD_CLASS_NONE"


## The categories the record lists: the visible check categories (Inhabitants once
## [param people_found]), then Operational.
static func categories(people_found: bool) -> Array[ThreatRules.Category]:
	var shown: Array[ThreatRules.Category] = ThreatRules.visible_categories(people_found)
	shown.append(ThreatRules.Category.OPERATIONAL)
	return shown


## The level of [param category] of [param world_id] as the record shows it.
static func shown_level(
	state: GameState, world_id: StringName, facts: WorldFacts, category: ThreatRules.Category
) -> String:
	var confidence: WorldReport.Confidence = _confidence(state, world_id, category)
	if confidence == WorldReport.Confidence.NONE:
		return RecordValues.UNKNOWN_TEXT
	if confidence != WorldReport.Confidence.POOR:
		return _tr(ThreatRules.level_key(ThreatRules.level_of(facts, category)))
	var estimate: PhotoCues.Estimate = photo_estimate(state, world_id, facts, category)
	if not estimate.is_known:
		return _tr(&"RECORD_THREAT_UNCLEAR")
	var level: String = _tr(ThreatRules.level_key(estimate.low))
	if estimate.high != estimate.low:
		level = _tr(&"DRONE_LEVEL_RANGE").format(
			{"low": level, "high": _tr(ThreatRules.level_key(estimate.high))}
		)
	var key: StringName = (
		&"RECORD_THREAT_CERTAIN" if estimate.is_certain else &"RECORD_VALUE_FROM_PHOTO"
	)
	return _tr(key).format({"value": level})


## The reasons shown with a Confirmed [param category], comma separated; "" otherwise.
static func reasons(
	state: GameState, world_id: StringName, facts: WorldFacts, category: ThreatRules.Category
) -> String:
	var entry: WorldReport.Entry = state.worlds.report_of(world_id).entry_of(
		WorldProgress.category_fact(category)
	)
	if entry == null or entry.confidence != WorldReport.Confidence.GOOD:
		return ""
	var keys: Array[StringName] = entry.reasons
	if keys.is_empty():
		keys = ThreatRules.assess(facts, category).reasons
	var names: PackedStringArray = []
	for key: StringName in keys:
		names.append(_tr(key))
	return ", ".join(names)


## The photo's estimate of [param category], raised for the Drones lost over [param world_id].
static func photo_estimate(
	state: GameState, world_id: StringName, facts: WorldFacts, category: ThreatRules.Category
) -> PhotoCues.Estimate:
	var estimate: PhotoCues.Estimate = PhotoCues.estimate(PhotoCues.cues_of(facts), category)
	var losses: int = state.probes.losses_of(world_id, category)
	return DroneRules.estimate_after_losses(estimate, losses)


## The highest level of a check category the base knows of [param world_id] (an estimate at its
## top); -1 while none is known.
static func highest_known(state: GameState, world_id: StringName, facts: WorldFacts) -> int:
	var highest: int = -1
	for category: ThreatRules.Category in ThreatRules.CHECK_CATEGORIES:
		var confidence: WorldReport.Confidence = _confidence(state, world_id, category)
		if confidence == WorldReport.Confidence.NONE:
			continue
		if confidence != WorldReport.Confidence.POOR:
			highest = maxi(highest, ThreatRules.level_of(facts, category))
			continue
		var estimate: PhotoCues.Estimate = photo_estimate(state, world_id, facts, category)
		if estimate.is_known:
			highest = maxi(highest, estimate.high)
	return highest


## The classification of [param world_id]: "Green", "Amber", "Red" or "Unclassified".
static func classification(state: GameState, world_id: StringName, facts: WorldFacts) -> String:
	var highest: int = highest_known(state, world_id, facts)
	return _tr(UNCLASSIFIED_KEY if highest < 0 else CLASS_KEYS[highest])


static func _confidence(
	state: GameState, world_id: StringName, category: ThreatRules.Category
) -> WorldReport.Confidence:
	var report: WorldReport = state.worlds.report_of(world_id)
	return report.confidence_of(WorldProgress.category_fact(category))


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
