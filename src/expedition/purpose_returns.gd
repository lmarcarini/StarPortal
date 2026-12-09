class_name PurposeReturns
extends RefCounted
## What each purpose adds on top of the members' own fields (location-record.md section 4, Step
## 4; m9-expeditions-first.md section 4), applied by ExpeditionReturns. confirm() takes the
## leader's field (ProfessionReturns.FIELDS) and the purpose's own facts (CONFIRMS) to Confirmed;
## the special actions:
## - Survey: every threat category confirmed with its reasons (even with nobody of its field),
##   landmarks and the Overview; the world Surveyed (Confidence +3 the first time, as "New world
##   surveyed").
## - Salvage with no target: the team searches; objects are marked recoverable, nothing comes home.
## - Archaeological: the far Ring's log copied (copy_far_log, once per world), and on ruins a 30%
##   chance of one more address; the marks documents of the world's targets.
## - Contact: on a world with a controller, its faction is met (a Receptive one gains a step, the
##   first time; AlignmentRules); on a world with people, the life and structures facts raised
##   to GOOD. Elsewhere nothing.
## Scientific and Salvage with a target are ExpeditionReturns'. Each appends finding icon ids to
## [code]found[/code] for the debrief. Call only from SimSystem.tick().
## Bible: docs/content/location-record.md section 4 (Step 4); m9-expeditions-first.md section 4

const _F := WorldReport.Fact

## Source id of every report fact a team raises.
const SOURCE: StringName = &"team"
## Chance in percent that an Archaeological trip to ruins finds one more address.
const RUINS_ADDRESS_PERCENT: int = 30
## Finding icon ids.
const FOUND_THREAT: StringName = &"threat"
const FOUND_TARGETS: StringName = &"eye"
const FOUND_ADDRESS: StringName = &"list"
const FOUND_CONTACT: StringName = &"hail"
## What each purpose takes to Confirmed besides its leader's field (location-record.md section 4).
const CONFIRMS: Dictionary[ExpeditionState.Purpose, Array] = {
	ExpeditionState.Purpose.SURVEY:
	[
		_F.THREAT,
		_F.THREAT_ENVIRONMENTAL,
		_F.THREAT_BIOLOGICAL,
		_F.THREAT_HOSTILE,
		_F.THREAT_TECHNOLOGICAL,
		_F.THREAT_ANOMALOUS,
		_F.THREAT_INHABITANTS,
		_F.THREAT_OPERATIONAL,
		_F.LOCATION_TYPE,
	],
	ExpeditionState.Purpose.SCIENTIFIC:
	[
		_F.MINERALS,
		_F.WATER,
		_F.BIOLOGICAL_RESOURCES,
		_F.RARE_MATERIAL,
		_F.ENERGY_POTENTIAL,
		_F.THREAT_ANOMALOUS,
		_F.STAR_SYSTEM,
	],
	ExpeditionState.Purpose.SALVAGE: [_F.THREAT_TECHNOLOGICAL, _F.WORKABLE],
	ExpeditionState.Purpose.ARCHAEOLOGICAL: [_F.TARGETS, _F.INSCRIPTIONS, _F.STRUCTURES],
	ExpeditionState.Purpose.CONTACT: [_F.INHABITANTS, _F.THREAT_BIOLOGICAL],
}


## Takes the leader's field of [param purpose] and its CONFIRMS on [param world_id] to Confirmed;
## returns the saved names of the facts that changed. A Survey that confirms the threat adds
## FOUND_THREAT to [param found].
static func confirm(
	state: GameState, world_id: StringName, purpose: int, found: Array[StringName]
) -> Array[String]:
	var field: Array = ProfessionReturns.FIELDS.get(PurposeRules.role_of(purpose), [])
	var list: Array = field.duplicate()
	for fact: WorldReport.Fact in CONFIRMS.get(purpose, []):
		if not fact in list:
			list.append(fact)
	var raised: Array[String] = ProfessionReturns.raise_all(
		state, world_id, list, WorldReport.Confidence.GOOD
	)
	if WorldReport.FACT_NAMES[_F.THREAT] in raised:
		found.append(FOUND_THREAT)
	if not LoreRules.reveal_purpose(state, world_id, purpose).is_empty():
		found.append(ProfessionReturns.FOUND_LORE)
	return raised


## A Survey's special action on [param world_id]: the world Surveyed, and Confidence +3 the
## first time ("New world surveyed").
static func survey(state: GameState, world_id: StringName) -> void:
	if WorldProgress.raise_status(state, world_id, WorldsState.WorldStatus.SURVEYED):
		ConfidenceEvents.raise(
			state, ConfidenceRules.SURVEYED, world_id, Vector2i(1, ConfidenceRules.SURVEY_CHANGE)
		)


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


## Records the address a trip to ruins found: the next nearest world after those the far log
## lists (the MOTH's Ring scan of an older log went with M11-04). An authored world has no
## world beyond its log: its out-links are the graph. True when one was added.
static func find_address(state: GameState, world_id: StringName) -> bool:
	var galaxy: GalaxyCatalogue = state.galaxy
	var origin: WorldRecord = galaxy.get_world(world_id)
	if origin == null or origin.is_authored:
		return false
	var known: int = ConsoleLog.entry_count(world_id)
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
		AlignmentRules.contact_trip(state, faction)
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
