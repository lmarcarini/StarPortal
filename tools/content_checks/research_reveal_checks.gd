class_name ContentCheckResearchReveal
extends RefCounted
## M7 checks of the research list (docs/content/research-and-progression.md sections 3 and
## 10): every project's discipline has a research building
## (permits need none), and every reveal condition can be
## met: a known condition type whose counter, held thing, faction, room, project or first trip
## step exists.
## Pure; one line per problem.
## Bible: docs/content/research-and-progression.md sections 3 and 10


## The problems of [param research] against [param rooms] and the [param ids] of every
## loaded def.
static func check(
	research: Array[ResearchDef], rooms: Array[RoomDef], ids: Dictionary[StringName, bool]
) -> Array[String]:
	var errors: Array[String] = []
	var housed: Dictionary[StringName, bool] = {}
	for room: RoomDef in rooms:
		if not room.research_discipline.is_empty():
			housed[room.research_discipline] = true
	for def: ResearchDef in research:
		if not def.is_permit() and not housed.has(def.discipline):
			errors.append("research %s: no building researches '%s'" % [def.id, def.discipline])
		for condition: ConditionDef in def.reveal_when + def.requires:
			var problem: String = _unmet(condition, ids)
			if not problem.is_empty():
				errors.append("research %s: reveal %s" % [def.id, problem])
	return errors


static func _unmet(condition: ConditionDef, ids: Dictionary[StringName, bool]) -> String:
	if condition is CountAtLeastCondition:
		var counter: StringName = (condition as CountAtLeastCondition).counter
		var known: Array = ProgressCounters.COUNTERS.values()
		known.append_array(
			[ProgressCounters.LOCKS, ProgressCounters.ALIEN_TALKS, ProgressCounters.COLLAPSES]
		)
		return "" if known.has(counter) else "counts unknown '%s'" % counter
	if condition is FieldTaskCondition:
		var task: StringName = (condition as FieldTaskCondition).task
		return "" if FieldTasks.TASKS.has(task) else "asks for unknown task '%s'" % task
	if condition is HeldAtLeastCondition:
		var what: StringName = (condition as HeldAtLeastCondition).what
		return "" if HeldAtLeastCondition.WHATS.has(what) else "holds unknown '%s'" % what
	if condition is PowerUsageAtLeastCondition:
		var percent: int = (condition as PowerUsageAtLeastCondition).percent
		return "" if percent > 0 and percent <= 100 else "needs %d%% power" % percent
	if condition is FirstTripCondition:
		var line: StringName = (condition as FirstTripCondition).line
		return "" if ScriptedTrip.STEPS.has(line) else "first trip has no step '%s'" % line
	if condition is RecordShowsCondition:
		var shows: RecordShowsCondition = condition
		var is_kit_band: bool = shows.band == KitDef.Band.HARSH or shows.band == KitDef.Band.EXTREME
		if shows.conditions.is_empty() or not is_kit_band:
			return "shows no condition, or band %d, not Harsh or Extreme" % shows.band
		return ""
	if condition is DocumentHeldCondition and condition.get_references().is_empty():
		return "waits for a document but names none"
	for reference: StringName in condition.get_references():
		if not ids.has(reference):
			return "references unknown '%s'" % reference
	if condition is StandingAtLeastCondition or condition is RoomBuiltCondition:
		return ""
	if condition is HasArtefactCondition or condition is ResearchDoneCondition:
		return ""
	if condition is DocumentHeldCondition:
		return ""
	return "uses a condition the reveal cannot meet"
