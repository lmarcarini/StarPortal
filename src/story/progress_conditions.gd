class_name ProgressConditions
extends RefCounted
## The M7 progress conditions, read only: counters (CountAtLeastCondition), what the player
## holds (HeldAtLeastCondition), the share of power drawn (PowerUsageAtLeastCondition) and a
## built room (RoomBuiltCondition) and the finished opening checklist
## (OpeningCompleteCondition, M14-03), the first trip's steps (FirstTripCondition), the
## field training's (FieldTrainingCondition) and a paper in the Archive (DocumentHeldCondition).
## StoryRules.check() hands them here.
## Bible: docs/content/research-and-progression.md sections 6 and 10

# Whether each kind of condition is a progress condition, by its script: requests ask every tick.
static var _handled: Dictionary[Script, bool] = {}


## True when [param condition] is one of the progress conditions.
static func handles(condition: ConditionDef) -> bool:
	if condition == null:
		return false
	var kind: Script = condition.get_script()
	if not _handled.has(kind):
		_handled[kind] = _is_progress(condition)
	return _handled[kind]


static func _is_progress(condition: ConditionDef) -> bool:
	return (
		condition is CountAtLeastCondition
		or condition is HeldAtLeastCondition
		or condition is PowerUsageAtLeastCondition
		or condition is RoomBuiltCondition
		or condition is OpeningCompleteCondition
		or condition is FirstTripCondition
		or condition is FieldTrainingCondition
		or condition is DocumentHeldCondition
		or condition is FieldTaskCondition
	)


## True when the progress [param condition] holds in [param state].
static func check(state: GameState, condition: ConditionDef) -> bool:
	if condition is CountAtLeastCondition:
		var count: CountAtLeastCondition = condition
		return ProgressCounters.value(state, count.counter) >= count.amount
	if condition is FieldTaskCondition:
		var asked: FieldTaskCondition = condition
		return FieldTasks.count(state, asked.task) >= asked.amount
	if condition is HeldAtLeastCondition:
		var held: HeldAtLeastCondition = condition
		return held_count(state, held.what) >= held.amount
	if condition is PowerUsageAtLeastCondition:
		var supply: float = PowerRules.supply_mw(state)
		var share: float = 0.0 if supply <= 0.0 else PowerRules.allocated_mw(state) / supply
		return share * 100.0 >= float((condition as PowerUsageAtLeastCondition).percent)
	if condition is OpeningCompleteCondition:
		var line: StringName = (condition as OpeningCompleteCondition).line
		if not line.is_empty():
			return OpeningChecklist.is_done(state, line)
		return OpeningChecklist.is_issued(state) and OpeningChecklist.is_complete(state)
	if condition is FirstTripCondition:
		return ScriptedTrip.is_step_done(state, (condition as FirstTripCondition).line)
	if condition is FieldTrainingCondition:
		return FieldTraining.is_done(state, (condition as FieldTrainingCondition).line)
	if condition is DocumentHeldCondition:
		return (condition as DocumentHeldCondition).documents.any(state.archive.has_document)
	if condition is RoomBuiltCondition:
		var def_id: StringName = (condition as RoomBuiltCondition).room
		for room: RoomState in state.base.rooms:
			if room.def_id == def_id and PowerRules.is_standing(room):
				return true
	return false


## How many of [param what] [param state] holds (HeldAtLeastCondition.WHATS).
static func held_count(state: GameState, what: StringName) -> int:
	match what:
		&"artefacts":
			return state.artefacts.items.size()
		&"hazardous_artefacts":
			var count: int = 0
			for item: ArtefactRecord in state.artefacts.items:
				var def: ArtefactDef = state.artefact_defs.get(item.artefact)
				if def != null and def.hazard_chance_pct > 0:
					count += 1
			return count
		&"specimens":
			return state.artefacts.specimens.size()
		&"addresses":
			return state.address_book.entries.size()
	return 0
