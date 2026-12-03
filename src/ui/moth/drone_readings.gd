class_name DroneReadings
extends RefCounted
## What the Drone's flight screen lists after a flight (M11-05, docs/content/location-record.md
## section 4, Steps 2 and 3): a headline for the outcome, then the readings grouped by module.
## The Camera group always: each threat category as the photo estimates it ("Low–Moderate, from
## photo"; a loss over the world raises its estimate, DroneRules.estimate_after_losses). Then one
## group per module fitted: the facts it measured and its categories ("Moderate, measured"), or
## "No reading" when a failed flight lost it; nothing but the Camera on a lost Drone. Values come
## from the true facts the report now shows (WorldReportText). Pure: reads the state, changes
## nothing; translates with the TranslationServer so it can stay static.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)

## Title keys of the module groups, indexed by DroneRules.Module.
const MODULE_KEYS: Array[StringName] = [
	&"DRONE_GROUP_SENSOR",
	&"DRONE_GROUP_SAMPLER",
	&"DRONE_GROUP_LONG_RANGE",
	&"DRONE_GROUP_SPECTROMETER",
]
## Headline keys, indexed by DroneRules.Outcome.
const OUTCOME_KEYS: Array[StringName] = [
	&"DRONE_OUTCOME_OK", &"DRONE_OUTCOME_FAILED", &"DRONE_OUTCOME_LOST"
]
## Facts each module's group shows as values, indexed by DroneRules.Module.
const _VALUE_FACTS: Array[Array] = [
	[WorldReport.Fact.ATMOSPHERE, WorldReport.Fact.TEMPERATURE, WorldReport.Fact.RADIATION],
	[WorldReport.Fact.BIOHAZARD],
	[WorldReport.Fact.TARGETS],
	[],
]
const _C := ThreatRules.Category
## Categories each module measures, indexed by DroneRules.Module.
const _MEASURED: Array[Array] = [
	[_C.ENVIRONMENTAL],
	[_C.BIOLOGICAL],
	[_C.HOSTILE],
	[_C.TECHNOLOGICAL, _C.ANOMALOUS],
]


## One group of readings: a title and its lines.
class Group:
	extends RefCounted
	## Translated title.
	var title: String = ""
	## Translated lines, in order.
	var lines: PackedStringArray = []


## The headline of a flight that ended with [param outcome] (a DroneRules.Outcome).
static func headline(outcome: int) -> String:
	return _tr(OUTCOME_KEYS[clampi(outcome, 0, OUTCOME_KEYS.size() - 1)])


## The groups for a flight over [param world_id] of [param state] that ended with
## [param outcome] (a DroneRules.Outcome), with [param read] the modules whose readings it
## brought and [param fitted] those it carried.
static func groups(
	state: GameState, world_id: StringName, outcome: int, read: Array[int], fitted: Array[int]
) -> Array[Group]:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null:
		return []
	var result: Array[Group] = [_camera(state, world_id, facts)]
	if outcome == DroneRules.Outcome.LOST:
		return result
	var report: WorldReport = state.worlds.report_of(world_id)
	for module: int in fitted:
		result.append(_module(module, read.has(module), facts, report))
	return result


## The Camera's group: every category the player sees, as the photo estimates it.
static func _camera(state: GameState, world_id: StringName, facts: WorldFacts) -> Group:
	var group := Group.new()
	group.title = _tr(&"DRONE_GROUP_CAMERA")
	var cues: Array[PhotoCues.Cue] = PhotoCues.cues_of(facts)
	for estimate: PhotoCues.Estimate in PhotoCues.estimates(cues, false):
		var losses: int = state.probes.losses_of(world_id, estimate.category)
		group.lines.append(estimate_line(DroneRules.estimate_after_losses(estimate, losses)))
	return group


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


## A module's group: its values and measured categories, or "No reading".
static func _module(module: int, was_read: bool, facts: WorldFacts, report: WorldReport) -> Group:
	var group := Group.new()
	group.title = _tr(MODULE_KEYS[module])
	if not was_read:
		group.lines.append(_tr(&"DRONE_LINE_NO_READING"))
		return group
	for fact: WorldReport.Fact in _VALUE_FACTS[module]:
		var name: String = _tr(WorldReportText.FACT_KEYS[fact])
		var value: String = WorldReportText.value(facts, report, fact)
		group.lines.append(_tr(&"DRONE_LINE_VALUE").format({"name": name, "value": value}))
	for category: ThreatRules.Category in _MEASURED[module]:
		var level: ThreatRules.Level = ThreatRules.level_of(facts, category)
		(
			group
			. lines
			. append(
				(
					_tr(&"DRONE_LINE_MEASURED")
					. format(
						{
							"category": _tr(ThreatRules.category_key(category)),
							"level": _tr(ThreatRules.level_key(level)),
						}
					)
				)
			)
		)
	return group


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
