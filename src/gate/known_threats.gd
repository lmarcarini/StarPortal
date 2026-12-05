class_name KnownThreats
extends RefCounted
## What the base knows of one threat category of a world, as a range of levels
## (docs/content/location-record.md sections 3 and 4): nothing while Unknown; the photo's
## estimate while Estimated (raised for each Drone lost there, DroneRules.estimate_after_losses),
## or no range when only a module's hint set it ("unclear"); the real level once Measured or
## Confirmed. The mission sheet sets the team's stars against it and the record shows it. Pure.
## Bible: docs/content/location-record.md section 3 (stars next to the known threat) and
## section 4 (Steps 2 and 3)


## The base's knowledge of one category.
class Known:
	extends RefCounted
	## The state of knowledge of the category.
	var confidence: WorldReport.Confidence = WorldReport.Confidence.NONE
	## The lowest and highest level known (ThreatRules.Level); -1 when there is no range.
	var low: int = -1
	var high: int = -1

	## True when the base knows a range (or the level) of the category.
	func is_known() -> bool:
		return high >= 0


## What [param state] knows of [param category] on [param world_id].
static func of(state: GameState, world_id: StringName, category: ThreatRules.Category) -> Known:
	var known := Known.new()
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null:
		return known
	var fact: WorldReport.Fact = WorldProgress.category_fact(category)
	known.confidence = state.worlds.report_of(world_id).confidence_of(fact)
	match known.confidence:
		WorldReport.Confidence.NONE:
			return known
		WorldReport.Confidence.POOR:
			var estimate: PhotoCues.Estimate = photo_estimate(state, world_id, facts, category)
			if estimate.is_known:
				known.low = estimate.low
				known.high = estimate.high
		_:
			known.low = ThreatRules.level_of(facts, category)
			known.high = known.low
	return known


## The photo's estimate of [param category] on [param facts], raised for the Drones lost over
## [param world_id].
static func photo_estimate(
	state: GameState, world_id: StringName, facts: WorldFacts, category: ThreatRules.Category
) -> PhotoCues.Estimate:
	var estimate: PhotoCues.Estimate = PhotoCues.estimate(PhotoCues.cues_of(facts), category)
	var losses: int = state.probes.losses_of(world_id, category)
	return DroneRules.estimate_after_losses(estimate, losses)
