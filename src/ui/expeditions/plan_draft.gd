class_name ExpeditionPlanDraft
extends RefCounted
## The team the player is putting together on the mission sheet (M9,
## docs/content/m9-expeditions-first.md section 3): the world, up to four people of any roles
## (the first is the leader, whose role sets the purpose), a Salvage target and the kits. It
## starts empty
## and is UI state only; the reason it cannot go is read from the game state through
## ExpeditionRules, and [method to_pick] gives SendTeamCommand or OrderMissionCommand its team.
## Bible: docs/content/m9-expeditions-first.md sections 2 and 3

## The world the team goes to.
var world_id: StringName = &""
## The people picked, leader first.
var people: Array[StringName] = []
## The Salvage target; &"" to search.
var target_id: StringName = &""
## The kits the team takes (M13-02): packed by LoadoutRules.pack() for the destination.
var loadout: Array[StringName] = []
## True once the player has picked kits themselves (only offered when the needed kits outnumber
## the slots).
var kits_chosen: bool = false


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


## Puts [param person_id] in place [param index] (0 leads) on a team of at most [param limit]
## (M18-06, the person picker): someone already on the team swaps with the place's holder; past
## the team's end they join at the end; else they take the place of its holder, who leaves.
func place(index: int, person_id: StringName, limit: int) -> void:
	var at: int = people.find(person_id)
	if at >= 0:
		swap(at, index)
		return
	if index < people.size():
		people[index] = person_id
	elif people.size() < limit:
		people.append(person_id)


## Swaps the people in places [param a] and [param b] (M18-06, a drag between places); a place
## past the team's end moves the other to the end.
func swap(a: int, b: int) -> void:
	if a == b or a < 0 or b < 0:
		return
	var size: int = people.size()
	if a < size and b < size:
		var held: StringName = people[a]
		people[a] = people[b]
		people[b] = held
		return
	var from: int = a if a < size else b
	if from < size:
		people.append(people.pop_at(from))


## The purpose the leader sets in [param state].
func purpose(state: GameState) -> ExpeditionState.Purpose:
	return PurposeRules.of_pick(state, to_pick())


## Chooses the Salvage target [param target] (&"" to search).
func choose_target(target: StringName) -> void:
	target_id = target


## Takes [param kit_id] into the loadout, or out when chosen. Does nothing with [param limit] kits
## chosen already.
func toggle_kit(kit_id: StringName, limit: int) -> void:
	kits_chosen = true
	if kit_id in loadout:
		loadout.erase(kit_id)
	elif loadout.size() < limit:
		loadout.append(kit_id)


## Packs the kits for the destination in [param state] (LoadoutRules.pack()), keeping the
## player's own picks where there are more needed kits than slots.
func pack_kits(state: GameState) -> void:
	loadout = LoadoutRules.pack(state, world_id, loadout, kits_chosen)


## Replaces the people with those of [param loaded] (SavedTeamRules.load_team()); the kits pack
## themselves for the destination, and the target stays.
func load_team(loaded: SavedTeamRules.Loaded) -> void:
	people = loaded.people.duplicate()


## The team to send.
func to_pick() -> TeamPick:
	var others: Array[StringName] = people.slice(1)
	var pick: TeamPick = TeamPick.create(leader_id(), others, target_id)
	pick.loadout = loadout.duplicate()
	return pick


## Why the team cannot be picked as it is in [param state], or &"" (the people only).
func error(state: GameState) -> StringName:
	var error_code: StringName = ExpeditionRules.team_error(state, to_pick())
	if error_code.is_empty():
		error_code = ExpeditionRules.target_error(state, world_id, to_pick())
	if error_code.is_empty():
		error_code = LoadoutRules.beyond_error(state, world_id)
	return error_code
