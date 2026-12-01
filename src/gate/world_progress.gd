class_name WorldProgress
extends RefCounted
## The one place world states and report confidences change, for commands and systems alike
## (the MOTH, the canister, a returning team, a conversation's end): each change only goes up,
## and each real change posts its event. Call only from Command.apply() or SimSystem.tick().
## Events: world_status_changed(world_id, status) and
## world_fact_raised(world_id, fact, confidence).
## Bible: docs/content/m3-beyond-the-ring.md section 3 (a world's state never goes down) and
## section 2 (confidence only goes up)

## Source id of the pole camera's horizon record.
const POLE_CAMERA_SOURCE: StringName = &"pole_camera"
## Source id of a hazard fact from Atmospheric sampling (S03).
const SAMPLING_SOURCE: StringName = &"sampling"
## Source id of a threat category a team confirmed by meeting it in a field event.
const CATEGORY_SOURCE: StringName = &"team"
## Confidence the horizon record gives the facts its sampling line measures (atmosphere,
## temperature, radiation): FAIR, a direct reading shown as its true value.
const POLE_CAMERA_CONFIDENCE: WorldReport.Confidence = WorldReport.Confidence.FAIR


## Raises [param world_id] to [param status] in [param state] and posts world_status_changed.
## Returns false, changing nothing, when the status is not higher than the current one.
static func raise_status(
	state: GameState, world_id: StringName, status: WorldsState.WorldStatus
) -> bool:
	if world_id.is_empty() or status <= state.worlds.status_of(world_id):
		return false
	state.worlds.statuses[world_id] = status
	state.events.post(&"world_status_changed", [world_id, status as int])
	return true


## Records what the horizon record of [param world_id] tells: atmosphere, temperature and
## radiation to POLE_CAMERA_CONFIDENCE and the threat to POOR ("poor (horizon record)"), each
## only if higher. Call when the pole camera takes the record.
static func record_horizon(state: GameState, world_id: StringName) -> void:
	var measured: Array[WorldReport.Fact] = [
		WorldReport.Fact.ATMOSPHERE, WorldReport.Fact.TEMPERATURE, WorldReport.Fact.RADIATION
	]
	for fact: WorldReport.Fact in measured:
		raise_fact(
			state, FactChange.create(world_id, fact, POLE_CAMERA_CONFIDENCE, POLE_CAMERA_SOURCE)
		)
	raise_fact(
		state,
		FactChange.create(
			world_id, WorldReport.Fact.THREAT, WorldReport.Confidence.POOR, POLE_CAMERA_SOURCE
		)
	)


## Atmospheric sampling (S03): the pole camera's samples also give [param world_id]'s
## hazards (biohazard and atmosphere) at good confidence, before a team goes.
static func record_hazards(state: GameState, world_id: StringName) -> void:
	for fact: WorldReport.Fact in [WorldReport.Fact.BIOHAZARD, WorldReport.Fact.ATMOSPHERE]:
		raise_fact(
			state, FactChange.create(world_id, fact, WorldReport.Confidence.GOOD, SAMPLING_SOURCE)
		)


## Raises [param change]'s fact of its world to its confidence, stamped with the current tick,
## and posts world_fact_raised. Returns false, changing nothing, when it is not higher.
static func raise_fact(state: GameState, change: FactChange) -> bool:
	if change.world_id.is_empty():
		return false
	var report: WorldReport = state.worlds.reports.get(change.world_id)
	if report == null:
		report = WorldReport.new()
	if not report.raise(change.fact, change.confidence, change.source, state.clock.tick):
		return false
	state.worlds.reports[change.world_id] = report
	state.events.post(
		&"world_fact_raised", [change.world_id, change.fact as int, change.confidence as int]
	)
	return true


## Raises the threat of [param world_id] to GOOD from [param source] (a team's survey), with
## the reasons ThreatReasons gives for [param facts], stored in the world report. Returns false,
## changing nothing, when the threat is already GOOD.
static func raise_threat_good(
	state: GameState, world_id: StringName, source: StringName, facts: WorldFacts
) -> bool:
	var change := FactChange.create(
		world_id, WorldReport.Fact.THREAT, WorldReport.Confidence.GOOD, source
	)
	if not raise_fact(state, change):
		return false
	state.worlds.reports[world_id].entry_of(WorldReport.Fact.THREAT).reasons = (ThreatReasons.of(
		facts
	))
	return true


## The report fact of [param category] (WorldReport.Fact.THREAT_ENVIRONMENTAL onwards).
static func category_fact(category: ThreatRules.Category) -> WorldReport.Fact:
	return (WorldReport.Fact.THREAT_ENVIRONMENTAL + category) as WorldReport.Fact


## Confirms threat [param category] of [param world_id] (GOOD) from [param source] and adds
## [param reason] (a translation key) to its reasons once: a team met it in a field event.
## Posts world_fact_raised the first time it is confirmed. Returns false when nothing changed.
static func confirm_category(
	state: GameState, world_id: StringName, category: ThreatRules.Category, reason: StringName
) -> bool:
	var fact: WorldReport.Fact = category_fact(category)
	var change := FactChange.create(world_id, fact, WorldReport.Confidence.GOOD, CATEGORY_SOURCE)
	var raised: bool = raise_fact(state, change)
	var report: WorldReport = state.worlds.reports.get(world_id)
	var entry: WorldReport.Entry = null if report == null else report.entry_of(fact)
	if entry == null or entry.confidence != WorldReport.Confidence.GOOD:
		return raised
	if reason.is_empty() or reason in entry.reasons:
		return raised
	entry.reasons.append(reason)
	return true


## Raises target [param target_id] of [param world_id] to [param target_state] (a Close look
## marks an object RECOVERABLE; a Recover marks it RECOVERED) and posts
## world_target_changed(world id, target id, state). Returns false when it is not higher.
static func raise_target(
	state: GameState, world_id: StringName, target_id: StringName, target_state: TargetStates.State
) -> bool:
	if not state.worlds.targets.raise(world_id, target_id, target_state):
		return false
	state.events.post(&"world_target_changed", [world_id, target_id, target_state as int])
	return true


## One requested rise of a report fact: which world, which fact, to what confidence, and the
## source that raised it.
class FactChange:
	extends RefCounted
	## The world.
	var world_id: StringName
	## The fact.
	var fact: WorldReport.Fact
	## The new confidence; must be above the current one to apply.
	var confidence: WorldReport.Confidence
	## What raised it, e.g. &"moth".
	var source: StringName

	## Returns a change of [param fact_value] of [param world] to [param level] from [param from].
	static func create(
		world: StringName,
		fact_value: WorldReport.Fact,
		level: WorldReport.Confidence,
		from: StringName
	) -> FactChange:
		var change := FactChange.new()
		change.world_id = world
		change.fact = fact_value
		change.confidence = level
		change.source = from
		return change
