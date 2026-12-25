class_name FieldTasks
extends RefCounted
## What a project can ask the player to do in the field before it starts (owner, 2026-12-24), and
## how far each is. Pure, read only: collapses are a counter; the rest is read from the dial log,
## the trip pages, the Drone's photos and the Archive, so older saves count too.
## Bible: docs/content/research-and-progression.md section 10 ("Something to do first")

## Wormholes seen to collapse under the strain of what went through them.
const COLLAPSES: StringName = &"collapses"
## Different buried Rings found: a dial there was Blocked.
const BURIED_RINGS: StringName = &"buried_rings"
## Trips home with their work done from a world with a Harsh or Extreme condition.
const HARSH_TRIPS: StringName = &"harsh_trips"
## Trips home with their work done and nobody hurt.
const CLEAN_TRIPS: StringName = &"clean_trips"
## Different worlds of ruins a team came home from with its work done.
const RUINED_WORLDS: StringName = &"ruined_worlds"
## Different worlds with animals to be seen that the Drone has photographed.
const ANIMAL_WORLDS: StringName = &"animal_worlds"
## Papers held that show alien writing (DocumentDef.alien_text).
const ALIEN_PAPERS: StringName = &"alien_papers"
## Every task a FieldTaskCondition may name.
const TASKS: Array[StringName] = [
	COLLAPSES, BURIED_RINGS, HARSH_TRIPS, CLEAN_TRIPS, RUINED_WORLDS, ANIMAL_WORLDS, ALIEN_PAPERS
]


## How many times [param task] is done in [param state].
static func count(state: GameState, task: StringName) -> int:
	match task:
		COLLAPSES:
			return ProgressCounters.value(state, ProgressCounters.COLLAPSES)
		BURIED_RINGS:
			return _buried_rings(state)
		HARSH_TRIPS:
			return _done_trips(state).filter(_is_harsh.bind(state)).size()
		CLEAN_TRIPS:
			return (
				_done_trips(state)
				. filter(func(page: TripPage) -> bool: return page.injuries.is_empty())
				. size()
			)
		RUINED_WORLDS:
			return _ruined_worlds(state)
		ANIMAL_WORLDS:
			return state.worlds.horizon_records.keys().filter(_shows_animals.bind(state)).size()
		ALIEN_PAPERS:
			return _alien_papers(state)
	return 0


static func _buried_rings(state: GameState) -> int:
	var found: Dictionary[StringName, bool] = {}
	for entry: DialLogEntry in state.gate.dial_log:
		if entry.outcome != DialOutcome.Kind.BLOCKED or state.galaxy == null:
			continue
		var world: WorldRecord = state.galaxy.get_world(entry.world_id)
		if world != null and world.ring_status == WorldDef.RingStatus.BURIED:
			found[entry.world_id] = true
	return found.size()


static func _done_trips(state: GameState) -> Array[TripPage]:
	return state.expeditions.trips.filter(
		func(page: TripPage) -> bool: return page.outcome == "success"
	)


static func _is_harsh(page: TripPage, state: GameState) -> bool:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, page.world_id)
	return facts != null and ConditionRules.worst_band(facts) >= KitDef.Band.HARSH


static func _ruined_worlds(state: GameState) -> int:
	var found: Dictionary[StringName, bool] = {}
	for page: TripPage in _done_trips(state):
		var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, page.world_id)
		if facts != null and facts.structures == WorldDef.Structures.RUINS:
			found[page.world_id] = true
	return found.size()


static func _shows_animals(world_id: StringName, state: GameState) -> bool:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	return facts != null and facts.animals >= WorldDef.Animals.PRESENT


static func _alien_papers(state: GameState) -> int:
	var found: int = 0
	for def: DocumentDef in state.document_defs:
		if def.alien_text and state.archive.has_document(def.id):
			found += 1
	return found
