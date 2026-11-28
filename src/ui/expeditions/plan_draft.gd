class_name ExpeditionPlanDraft
extends RefCounted
## The team the player is putting together on the mission sheet (M9,
## docs/content/m9-expeditions-first.md section 3): the world, up to four people of any roles
## (the first is the leader, whose role sets the purpose) and a Salvage target. It starts empty
## and is UI state only; the reason it cannot go is read from the game state through
## ExpeditionRules, and [method to_pick] gives SendTeamCommand or OrderMissionCommand its team.
## Bible: docs/content/m9-expeditions-first.md sections 2 and 3

## The world the team goes to.
var world_id: StringName = &""
## The people picked, leader first.
var people: Array[StringName] = []
## The Salvage target; &"" to search.
var target_id: StringName = &""
## Twice the field days (Field camp).
var long_stay: bool = false


## An empty draft for [param world].
static func for_world(world: StringName) -> ExpeditionPlanDraft:
	var draft: ExpeditionPlanDraft = ExpeditionPlanDraft.new()
	draft.world_id = world
	return draft


## The recoverable targets on [param world] in [param state], in the world's order.
static func targets(state: GameState, world: StringName) -> Array[WorldTarget]:
	var found: Array[WorldTarget] = []
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world)
	if facts == null:
		return found
	for target: WorldTarget in facts.targets:
		if state.worlds.targets.is_recoverable(world, target.id):
			found.append(target)
	return found


## The leader's id; &"" when nobody is picked.
func leader_id() -> StringName:
	return people[0] if not people.is_empty() else &""


## Adds [param person_id] (to the end; the first picked leads) or, when picked, takes them off
## (the next member then leads). Does nothing on a team of [param limit] already.
func toggle(person_id: StringName, limit: int) -> void:
	if person_id in people:
		people.erase(person_id)
		return
	if people.size() < limit:
		people.append(person_id)


## Puts [param person_id] (already picked) in the leader's place; the old leader takes theirs.
func make_leader(person_id: StringName) -> void:
	var at: int = people.find(person_id)
	if at <= 0:
		return
	people[at] = people[0]
	people[0] = person_id


## The purpose the leader sets in [param state].
func purpose(state: GameState) -> ExpeditionState.Purpose:
	return PurposeRules.of_pick(state, to_pick())


## Chooses the Salvage target [param target] (&"" to search).
func choose_target(target: StringName) -> void:
	target_id = target


## The team to send.
func to_pick() -> TeamPick:
	var others: Array[StringName] = people.slice(1)
	return TeamPick.create(leader_id(), others, target_id, long_stay)


## Why the team cannot be picked as it is in [param state], or &"" (the people only).
func error(state: GameState) -> StringName:
	var error_code: StringName = ExpeditionRules.team_error(state, to_pick())
	if error_code.is_empty():
		error_code = ExpeditionRules.target_error(state, world_id, to_pick())
	return error_code
