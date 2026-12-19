class_name LocationIndexRules
extends RefCounted
## What the Office's Locations drawer shows (M18-07, docs/content/m18-simple-record.md section 7):
## every known location except home, filtered by a divider (All, Not surveyed, Report due, Team
## there, Pinned) and by biome chips (none means all; a location whose biome is not on file shows
## only with no chip on), sorted by Name, Address, Threat or Last visit (newest first, the
## default). Pins are the Address Book's (AddressEntry.pinned). Pure: reads the state.
## Bible: docs/content/m18-simple-record.md section 7

## The divider tabs.
enum Filter { ALL, NOT_SURVEYED, REPORT_DUE, TEAM_THERE, PINNED }
## The sort switch's positions.
enum Sort { NAME, ADDRESS, THREAT, LAST_VISIT }

## Divider labels, indexed by Filter.
const FILTER_KEYS: Array[StringName] = [
	&"LOCATIONS_ALL",
	&"LOCATIONS_NOT_SURVEYED",
	&"LOCATIONS_REPORT_DUE",
	&"LOCATIONS_TEAM_THERE",
	&"LOCATIONS_PINNED",
]
## Sort labels, indexed by Sort.
const SORT_KEYS: Array[StringName] = [
	&"LOCATIONS_SORT_NAME",
	&"LOCATIONS_SORT_ADDRESS",
	&"LOCATIONS_SORT_THREAT",
	&"LOCATIONS_SORT_LAST_VISIT",
]


## Every known location (status above UNKNOWN) except home, in no set order.
static func known(state: GameState) -> Array[StringName]:
	var found: Array[StringName] = []
	var home: StringName = state.galaxy.home().id if state.galaxy != null else &""
	for world_id: StringName in state.worlds.statuses:
		if world_id != home and state.worlds.status_of(world_id) > WorldsState.WorldStatus.UNKNOWN:
			found.append(world_id)
	return found


## True when [param world_id] passes [param filter].
static func passes(state: GameState, world_id: StringName, filter: Filter) -> bool:
	match filter:
		Filter.NOT_SURVEYED:
			return RecordFolderText.threat_level(state, world_id) < 0
		Filter.REPORT_DUE:
			return ReportRules.total_k(ReportRules.due(state, world_id)) > 0
		Filter.TEAM_THERE:
			return state.expeditions.is_out_at(world_id)
		Filter.PINNED:
			return is_pinned(state, world_id)
	return true


## How many known locations pass [param filter].
static func count(state: GameState, filter: Filter) -> int:
	var total: int = 0
	for world_id: StringName in known(state):
		total += 1 if passes(state, world_id, filter) else 0
	return total


## The locations shown under [param filter] and [param biomes] (WorldDef.Biome values; empty for
## all), sorted by [param sort].
static func shown(
	state: GameState, filter: Filter, biomes: Array[int], sort: Sort
) -> Array[StringName]:
	var found: Array[StringName] = []
	for world_id: StringName in known(state):
		if not passes(state, world_id, filter):
			continue
		if not biomes.is_empty() and not biomes.has(biome_of(state, world_id)):
			continue
		found.append(world_id)
	var keys: Dictionary[StringName, Array] = {}
	for world_id: StringName in found:
		keys[world_id] = [sort_key(state, world_id, sort), String(world_id)]
	found.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			var ka: Array = keys[a]
			var kb: Array = keys[b]
			return ka[0] < kb[0] if ka[0] != kb[0] else ka[1] < kb[1]
	)
	return found


## The key [param world_id] sorts by under [param sort] (smaller first).
static func sort_key(state: GameState, world_id: StringName, sort: Sort) -> Variant:
	match sort:
		Sort.NAME:
			var name: String = state.worlds.name_of(world_id)
			return "~" if name.is_empty() else name.to_lower()
		Sort.ADDRESS:
			return AddressCode.of_world(world_id, state)
		Sort.THREAT:
			return -RecordFolderText.threat_level(state, world_id)
	return -last_visit(state, world_id)


## The biome of [param world_id] (WorldDef.Biome) once the Drone has flown; -1 before.
static func biome_of(state: GameState, world_id: StringName) -> int:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	var report: WorldReport = state.worlds.report_of(world_id)
	if facts == null or not WorldReportRules.is_on_file(report, WorldReport.Fact.CLIMATE):
		return -1
	return facts.biome


## The last tick [param world_id] was dialled or its record changed; -1 for never.
static func last_visit(state: GameState, world_id: StringName) -> int:
	var latest: int = RecordText.updated_tick(state, world_id)
	var entry: AddressEntry = entry_of(state, world_id)
	if entry != null:
		latest = maxi(latest, entry.last_dialed_tick)
	return latest


## True when the Address Book entry of [param world_id] is pinned.
static func is_pinned(state: GameState, world_id: StringName) -> bool:
	var entry: AddressEntry = entry_of(state, world_id)
	return entry != null and entry.pinned


## The Address Book entry of [param world_id]; null for none.
static func entry_of(state: GameState, world_id: StringName) -> AddressEntry:
	for entry: AddressEntry in state.address_book.entries:
		if entry.world_id == world_id:
			return entry
	return null
