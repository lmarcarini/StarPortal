class_name SavedTeamRules
extends RefCounted
## Pure rules of saved teams (card #587, docs/content/m9-expeditions-first.md section 10): the
## teams the player keeps as favourites on the mission sheet's tabs. One per leader, at most
## MAX_SAVED. Loading is UI state only: it gives the people who can go now (those at work in a
## room too) and the kits, and
## says who it left out and why. No side effects.
## Bible: docs/content/m9-expeditions-first.md section 10

## Refusals.
const NO_LEADER: StringName = &"no_leader"
const SAVED_TEAMS_FULL: StringName = &"saved_teams_full"
## Most teams saved (a single constant: the Ready Room may tie it to research later).
const MAX_SAVED: int = 5


## What loading a saved team gives.
class Loaded:
	extends RefCounted
	## The people picked: those who can go now, in saved order, the first leads.
	var people: Array[StringName] = []
	## The saved kits, cut to the kits a team takes.
	var loadout: Array[StringName] = []
	## Saved people who cannot go, in saved order.
	var left_out: Array[StringName] = []
	## Why each of them cannot go (ExpeditionRules.person_error()), by person id.
	var reasons: Dictionary[StringName, StringName] = {}


## Why [param pick] cannot be saved in [param state], or &"": nobody picked, an unknown person,
## a loadout LoadoutRules refuses, or five teams saved already and a leader who leads none.
## The people need not be free.
static func save_error(state: GameState, pick: TeamPick) -> StringName:
	if pick.leader_id.is_empty():
		return NO_LEADER
	for person_id: StringName in pick.ids():
		if state.staff.find_person(person_id) == null:
			return StaffRules.UNKNOWN_PERSON
	var kit_error: StringName = LoadoutRules.error(state, pick.loadout)
	if not kit_error.is_empty():
		return kit_error
	if state.staff.saved_teams.size() >= MAX_SAVED and find(state, pick.leader_id) == null:
		return SAVED_TEAMS_FULL
	return &""


## The saved team led by [param leader_id], or null.
static func find(state: GameState, leader_id: StringName) -> SavedTeam:
	for saved: SavedTeam in state.staff.saved_teams:
		if saved.leader_id == leader_id:
			return saved
	return null


## What loading [param saved] gives in [param state]: the people who can go in saved order
## (cut to the team size), the kits (cut to LoadoutRules.max_kits()) and who was left out.
static func load_team(state: GameState, saved: SavedTeam) -> Loaded:
	var loaded: Loaded = Loaded.new()
	var limit: int = OfficePerks.team_size(state)
	for person_id: StringName in saved.ids():
		var error: StringName = ExpeditionRules.person_error(state, person_id)
		if not error.is_empty():
			loaded.left_out.append(person_id)
			loaded.reasons[person_id] = error
		elif loaded.people.size() < limit:
			loaded.people.append(person_id)
	var kits: int = LoadoutRules.max_kits(state)
	loaded.loadout = saved.loadout.slice(0, kits)
	return loaded


## How many of [param saved]'s people can go in [param state].
static func free_count(state: GameState, saved: SavedTeam) -> int:
	var count: int = 0
	for person_id: StringName in saved.ids():
		if ExpeditionRules.person_error(state, person_id).is_empty():
			count += 1
	return count


## True when [param pick] has the people of [param saved]: the same leader and the same members
## in any order. Kits are left out: a team packs them for each destination (noise audit,
## 2026-12-12).
static func equals(saved: SavedTeam, pick: TeamPick) -> bool:
	if saved.leader_id != pick.leader_id:
		return false
	return _same_set(saved.member_ids, pick.member_ids)


## True when [param pick]'s leader leads a saved team that it does not equal (UPDATE TEAM).
static func would_update(state: GameState, pick: TeamPick) -> bool:
	var saved: SavedTeam = find(state, pick.leader_id)
	return saved != null and not equals(saved, pick)


## The number of the team out that [param person_id] is on, or 0 when on none.
static func team_number_of(state: GameState, person_id: StringName) -> int:
	for team: ExpeditionState in state.expeditions.teams():
		if person_id in team.away_ids():
			return team.number
	return 0


static func _same_set(a: Array[StringName], b: Array[StringName]) -> bool:
	if a.size() != b.size():
		return false
	for id: StringName in a:
		if not id in b:
			return false
	return true
