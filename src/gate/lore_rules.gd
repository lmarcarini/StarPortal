class_name LoreRules
extends RefCounted
## Who uncovers a world's lore findings (WorldLoreDef; docs/content/act1-locations.md section 4).
## A returning team uncovers the entries listed for each member's profession and for the
## expedition's purpose (ProfessionReturns, PurposeReturns); a Drone flight those listed for the
## Drone (DroneFlightEffects). Each is kept in WorldsState.lore, shown under the Analyst's findings
## (RecordText)
## and paid as a historical discovery (ReportRules). Reveals only add. Call the reveal functions
## only from Command.apply() or SimSystem.tick(); the reads are pure.
## Events: world_lore_found(world_id, lore_id).
## Bible: docs/content/act1-locations.md section 4; location-record.md section 5 (the record)

## Source id of a finding a purpose uncovered, whoever was on the team.
const TEAM_SOURCE: StringName = &"team"
## Source id of a finding a Drone flight uncovered.
const DRONE_SOURCE: StringName = &"drone"


## Uncovers the entries of [param world_id] that [param role] (a member's profession) lists;
## returns the ids newly found.
static func reveal_role(
	state: GameState, world_id: StringName, role: StringName
) -> Array[StringName]:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null:
		return []
	var found: Array[StringName] = []
	for entry: WorldLoreDef in facts.lore:
		if role in entry.roles and _add(state, world_id, entry.id, role):
			found.append(entry.id)
	return found


## Uncovers the entries of [param world_id] that [param purpose] (ExpeditionState.Purpose) lists;
## returns the ids newly found.
static func reveal_purpose(
	state: GameState, world_id: StringName, purpose: int
) -> Array[StringName]:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null:
		return []
	var found: Array[StringName] = []
	for entry: WorldLoreDef in facts.lore:
		if purpose in entry.purposes and _add(state, world_id, entry.id, TEAM_SOURCE):
			found.append(entry.id)
	return found


## Uncovers the entries of [param world_id] that the Drone lists; returns the ids newly found.
static func reveal_drone(state: GameState, world_id: StringName) -> Array[StringName]:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null:
		return []
	var found: Array[StringName] = []
	for entry: WorldLoreDef in facts.lore:
		if entry.by_drone and _add(state, world_id, entry.id, DRONE_SOURCE):
			found.append(entry.id)
	return found


## The entries of [param world_id] the base has uncovered, in the world's order.
static func known(state: GameState, world_id: StringName) -> Array[WorldLoreDef]:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	var list: Array[WorldLoreDef] = []
	if facts == null:
		return list
	for entry: WorldLoreDef in facts.lore:
		if state.worlds.lore.is_known(world_id, entry.id):
			list.append(entry)
	return list


static func _add(
	state: GameState, world_id: StringName, lore_id: StringName, source: StringName
) -> bool:
	if not state.worlds.lore.add(world_id, lore_id, source, state.clock.tick):
		return false
	state.events.post(&"world_lore_found", [world_id, lore_id])
	return true
