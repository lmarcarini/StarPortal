class_name PurposeReturns
extends RefCounted
## What the M9 purposes other than the Scientific survey and the Salvage of a target bring back
## (docs/content/m9-expeditions-first.md section 4), applied by ExpeditionReturns:
## - Military: the threat raised to GOOD with its reasons, every object on the world marked
##   recoverable (as a MOTH Close look, with its marks document), and the world counted as Probed
##   so later trips are not blind.
## - Salvage with no target: the team searches; objects are marked recoverable, nothing comes home.
## - Archaeological: the far Ring's log copied (copy_far_log, once per world), and on ruins a 30%
##   chance of one more address; the marks documents of the world's targets.
## - Contact: on a world with a controller, its faction is met and standing +2; on a world with
##   people, the life and structures facts raised to GOOD. Elsewhere nothing.
## Each appends finding icon ids to [code]found[/code] for the debrief. Call only from
## SimSystem.tick().
## Bible: docs/content/m9-expeditions-first.md section 4

## Source id of every report fact a team raises.
const SOURCE: StringName = &"team"
## Chance in percent that an Archaeological trip to ruins finds one more address.
const RUINS_ADDRESS_PERCENT: int = 30
## Standing a Contact trip gains with the world's faction.
const CONTACT_STANDING: int = 2
## Cause key of that standing change.
const CONTACT_CAUSE: StringName = &"CAUSE_TEAM_CONTACT"
## Finding icon ids.
const FOUND_THREAT: StringName = &"threat"
const FOUND_TARGETS: StringName = &"eye"
const FOUND_ADDRESS: StringName = &"list"
const FOUND_CONTACT: StringName = &"hail"


## A Military reconnaissance of [param world_id].
static func military(state: GameState, world_id: StringName, found: Array[StringName]) -> void:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts != null and WorldProgress.raise_threat_good(state, world_id, SOURCE, facts):
		found.append(FOUND_THREAT)
	WorldProgress.raise_status(state, world_id, WorldsState.WorldStatus.PROBED)
	mark_targets(state, world_id, found)


## Marks every object of [param world_id] recoverable and files the targets' marks documents.
static func mark_targets(state: GameState, world_id: StringName, found: Array[StringName]) -> void:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null:
		return
	var any: bool = false
	for target: WorldTarget in facts.targets:
		if target.is_object:
			var raised: bool = WorldProgress.raise_target(
				state, world_id, target.id, TargetStates.State.RECOVERABLE
			)
			any = any or raised
		_deliver_marks(state, target)
	if any:
		found.append(FOUND_TARGETS)


## An Archaeological expedition to [param world_id]: the far log, then the ruins roll with
## [param rng] (the expedition's seeded generator).
static func archaeological(
	state: GameState, world_id: StringName, rng: RandomNumberGenerator, found: Array[StringName]
) -> void:
	var added: int = copy_far_log(state, world_id)
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	var roll: int = rng.randi_range(0, 99)
	if facts != null and facts.structures == WorldDef.Structures.RUINS:
		if roll < RUINS_ADDRESS_PERCENT and find_address(state, world_id):
			added += 1
	if facts != null:
		for target: WorldTarget in facts.targets:
			_deliver_marks(state, target)
	if added > 0:
		found.append(FOUND_ADDRESS)


## Copies the far Ring's log of [param world_id] into the Address Book (M9-04): the first time
## only, one far-log entry per listed world (ConsoleLog), newest first and already written for
## CAIRN, unless the book holds it. Returns the addresses added; posts far_log_copied and
## address_book_changed.
static func copy_far_log(state: GameState, world_id: StringName) -> int:
	if state.galaxy == null or state.worlds.is_log_copied(world_id):
		return 0
	var keys: Array[String] = ConsoleLog.listed_keys(state, world_id)
	keys.reverse()
	var added: int = 0
	for key: String in keys:
		if state.address_book.find(key) == null:
			var entry := AddressEntry.create(key, AddressEntry.Source.CONSOLE, world_id)
			state.address_book.entries.push_front(entry)
			added += 1
	state.worlds.logs_copied[world_id] = true
	state.events.post(&"far_log_copied", [world_id])
	state.events.post(&"address_book_changed", [])
	return added


## Records the address a trip to ruins found: the next nearest world after those the far log and
## its older log list. True when one was added.
static func find_address(state: GameState, world_id: StringName) -> bool:
	var galaxy: GalaxyCatalogue = state.galaxy
	var known: int = (
		ConsoleLog.entry_count(world_id) + MothRules.older_log_worlds(world_id, galaxy).size()
	)
	var nearest: Array[StringName] = ConsoleLog.nearest_worlds(world_id, galaxy, known + 1)
	if nearest.size() <= known:
		return false
	var key: String = galaxy.address_of(nearest[known], galaxy.home().origin_glyph).key()
	if state.address_book.find(key) != null:
		return false
	state.address_book.entries.push_front(
		AddressEntry.create(key, AddressEntry.Source.DOCUMENT, world_id)
	)
	state.events.post(&"address_book_changed", [])
	return true


## A Contact mission to [param world_id].
static func contact(state: GameState, world_id: StringName, found: Array[StringName]) -> void:
	var faction: StringName = _controller(state, world_id)
	if not faction.is_empty():
		FactionRules.meet(state, faction)
		FactionRules.change(state, faction, CONTACT_STANDING, CONTACT_CAUSE)
		found.append(FOUND_CONTACT)
		return
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null or facts.life != WorldDef.Life.PEOPLE:
		return
	for fact: WorldReport.Fact in [WorldReport.Fact.LIFE, WorldReport.Fact.STRUCTURES]:
		WorldProgress.raise_fact(
			state,
			WorldProgress.FactChange.create(world_id, fact, WorldReport.Confidence.GOOD, SOURCE)
		)
	found.append(FOUND_CONTACT)


static func _controller(state: GameState, world_id: StringName) -> StringName:
	if state.galaxy == null:
		return &""
	var record: WorldRecord = state.galaxy.get_world(world_id)
	return &"" if record == null else record.controller


static func _deliver_marks(state: GameState, target: WorldTarget) -> void:
	var marks: StringName = target.marks_document_id
	if not marks.is_empty() and not state.archive.has_document(marks):
		DeliverDocumentCommand.deliver(state, marks)
