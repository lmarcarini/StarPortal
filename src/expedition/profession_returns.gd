class_name ProfessionReturns
extends RefCounted
## What every member of a returning team adds to the location record, whatever the purpose
## (docs/content/location-record.md section 4, Step 4): each fills their field's part at least to
## Measured (FIELDS), and the team as a whole confirms what anyone living there for days learns
## (ANY_TEAM, Operational included). The Analyst also marks the world's objects recoverable and
## files their marks documents. Threat categories confirmed this way carry their reasons
## (ThreatRules.assess). Inhabitants are only ever touched once people have been found on some
## world (WorldsState.people_found), so the record never speaks of people before that.
## Call only from SimSystem.tick() (ExpeditionReturns).
## Bible: docs/content/location-record.md sections 4 (Step 4) and 5

const _F := WorldReport.Fact
## Source id of every fact a team raises.
const SOURCE: StringName = &"team"
## Finding icon id of lore uncovered.
const FOUND_LORE: StringName = &"eye"
## The facts each profession fills to Measured on any trip.
const FIELDS: Dictionary[StringName, Array] = {
	StartingStaff.SOLDIER: [_F.THREAT_HOSTILE, _F.LANDMARKS, _F.RING_SITE, _F.THREAT_OPERATIONAL],
	StartingStaff.ENGINEER:
	[_F.THREAT_ENVIRONMENTAL, _F.THREAT_TECHNOLOGICAL, _F.TERRAIN, _F.WORKABLE],
	StartingStaff.SCIENTIST:
	[
		_F.CLIMATE,
		_F.ATMOSPHERE,
		_F.TEMPERATURE,
		_F.TEMPERATURE_EXTREMES,
		_F.PLANTS,
		_F.ANIMALS,
		_F.MINERALS,
		_F.THREAT_ANOMALOUS,
		_F.STAR_SYSTEM,
	],
	StartingStaff.MEDIC: [_F.THREAT_BIOLOGICAL, _F.WATER, _F.BIOLOGICAL_RESOURCES, _F.BIOHAZARD],
	StartingStaff.ANALYST: [_F.TARGETS, _F.INSCRIPTIONS, _F.STRUCTURES],
}
## What any team confirms by living there: the Operational picture and the plain environment
## (location-record.md section 5, "any team C"). Terrain and water are not here since M18: they
## are study subjects (StudySubjects), filled only by the professions that study them.
const ANY_TEAM: Array[WorldReport.Fact] = [
	_F.CLIMATE,
	_F.WEATHER,
	_F.ATMOSPHERE,
	_F.GRAVITY,
	_F.DAY_LENGTH,
	_F.THREAT_OPERATIONAL,
]


## Fills the record of [param world_id] from [param people] (the team, leader first): each
## member's FIELDS to Measured, then ANY_TEAM to Confirmed. Returns what each changed, as fact
## names by person id (ANY_TEAM under the leader); finding icon ids go to [param found].
static func fill(
	state: GameState, world_id: StringName, people: Array[PersonState], found: Array[StringName]
) -> Dictionary[StringName, Array]:
	var added: Dictionary[StringName, Array] = {}
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null or people.is_empty():
		return added
	for person: PersonState in people:
		var list: Array = FIELDS.get(person.role, [])
		var raised: Array[String] = raise_all(state, world_id, list, WorldReport.Confidence.FAIR)
		if person.role == StartingStaff.ANALYST:
			PurposeReturns.mark_targets(state, world_id, found)
		if not LoreRules.reveal_role(state, world_id, person.role).is_empty():
			found.append(FOUND_LORE)
		_note(added, person.id, raised)
	var team: Array[String] = raise_all(state, world_id, ANY_TEAM, WorldReport.Confidence.GOOD)
	_note(added, people[0].id, team)
	return added


## Raises each of [param list] on [param world_id] to [param confidence]; returns the saved
## names of those that changed. Threat categories at GOOD gain their reasons; Inhabitants are
## skipped until people have been found anywhere.
static func raise_all(
	state: GameState, world_id: StringName, list: Array, confidence: WorldReport.Confidence
) -> Array[String]:
	var raised: Array[String] = []
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null:
		return raised
	for fact: WorldReport.Fact in list:
		if raise_one(state, world_id, fact, confidence, facts):
			raised.append(WorldReport.FACT_NAMES[fact])
	return raised


## Raises [param fact] of [param world_id] (true facts [param facts]) to [param confidence];
## true when it changed. A threat category confirmed gets every reason ThreatRules finds; the
## single threat confirmed gets ThreatReasons'.
static func raise_one(
	state: GameState,
	world_id: StringName,
	fact: WorldReport.Fact,
	confidence: WorldReport.Confidence,
	facts: WorldFacts
) -> bool:
	if fact == _F.THREAT_INHABITANTS and not state.worlds.people_found():
		return false
	var good: bool = confidence == WorldReport.Confidence.GOOD
	if fact == _F.THREAT and good:
		return WorldProgress.raise_threat_good(state, world_id, SOURCE, facts)
	if _is_category(fact) and good:
		return _confirm_category(state, world_id, fact, facts)
	return WorldProgress.raise_fact(
		state, WorldProgress.FactChange.create(world_id, fact, confidence, SOURCE)
	)


## The members of [param state]'s acting team still on the roster, leader first.
static func team(state: GameState) -> Array[PersonState]:
	var people: Array[PersonState] = []
	for person_id: StringName in state.expedition.member_ids():
		var person: PersonState = state.staff.find_person(person_id)
		if person != null:
			people.append(person)
	return people


static func _is_category(fact: WorldReport.Fact) -> bool:
	return fact >= _F.THREAT_ENVIRONMENTAL and fact <= _F.THREAT_OPERATIONAL


static func _confirm_category(
	state: GameState, world_id: StringName, fact: WorldReport.Fact, facts: WorldFacts
) -> bool:
	var category := (fact - _F.THREAT_ENVIRONMENTAL) as ThreatRules.Category
	var assessment: ThreatRules.Assessment = ThreatRules.assess(facts, category)
	var changed: bool = WorldProgress.confirm_category(state, world_id, category, &"")
	for reason: StringName in assessment.reasons:
		changed = WorldProgress.confirm_category(state, world_id, category, reason) or changed
	return changed


static func _note(
	added: Dictionary[StringName, Array], person_id: StringName, names: Array[String]
) -> void:
	if names.is_empty():
		return
	var list: Array = added.get(person_id, [])
	for name: String in names:
		if not name in list:
			list.append(name)
	added[person_id] = list
