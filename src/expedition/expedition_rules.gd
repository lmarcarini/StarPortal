class_name ExpeditionRules
extends RefCounted
## Pure rules of sending a team (M9, docs/content/m9-expeditions-first.md section 2): any open
## outgoing wormhole to a world with no team on it (one team per address, M10-02) takes a team of 1
## to 4 people of any roles, led by its first; the 10-minute margin of open time a departure needs
## on the wormhole's charge and on its time limit (m3-beyond-the-ring.md section 4, Departure). No
## side effects.
## Bible: docs/content/m9-expeditions-first.md sections 2 and 3; m10-many-teams.md section 1

## Refusals.
const LOCKED: StringName = &"expeditions_locked"
const TEAM_THERE: StringName = &"team_there"
const NOT_RECOVERABLE: StringName = &"target_not_recoverable"
const NO_LEADER: StringName = &"no_leader"
const TEAM_TOO_LARGE: StringName = &"team_too_large"
const DUPLICATE_MEMBER: StringName = &"duplicate_member"
const MEMBER_INJURED: StringName = &"member_injured"
const NO_WORMHOLE: StringName = &"no_wormhole"
const INCOMING_LOCK: StringName = &"incoming_lock"
const NOT_ENOUGH_TIME: StringName = &"not_enough_open_time"
const NO_ONE_FREE: StringName = &"no_one_free"
## Translation key of the reason shown when the wormhole has too little open time left:
## "Not enough open time to send a team (10 minutes needed)."
const NOT_ENOUGH_TIME_TEXT: String = "EXPEDITION_NOT_ENOUGH_TIME"
## Minutes (ticks) of open time a departure needs.
const MARGIN_TICKS: int = 10


## Why no team can go through the gate of [param state] now, whoever is picked, or &"": Expeditions
## unlocked, no team out on the connected world, an outgoing wormhole (not an answered incoming one)
## that is not collapsing, MARGIN_TICKS of open time left, and someone who can go.
static func gate_error(state: GameState) -> StringName:
	if not ExpeditionUnlock.is_unlocked(state):
		return LOCKED
	if state.expeditions.is_out_at(state.gate.connected_world_id):
		return TEAM_THERE
	if state.gate.mode != GateState.RingMode.LOCKED:
		return NO_WORMHOLE
	if state.gate.is_incoming_lock():
		return INCOMING_LOCK
	if InstabilityRules.is_collapsing(state):
		return InstabilityRules.COLLAPSING
	if open_ticks_left(state) < MARGIN_TICKS:
		return NOT_ENOUGH_TIME
	if free_people(state).is_empty() and people_at_posts(state).is_empty():
		return NO_ONE_FREE
	return &""


## Why [param pick] cannot go as a team in [param state], or &"": a leader, at most
## OfficePerks.team_size() people (four, five with Expedition training), nobody twice, everyone
## known, on base and not injured, and a loadout of developed kits (LoadoutRules.error). Roles do
## not matter.
static func team_error(state: GameState, pick: TeamPick) -> StringName:
	if pick == null or pick.leader_id.is_empty():
		return NO_LEADER
	var ids: Array[StringName] = pick.ids()
	if ids.size() > OfficePerks.team_size(state):
		return TEAM_TOO_LARGE
	var seen: Array[StringName] = []
	for person_id: StringName in ids:
		if person_id.is_empty() or person_id in seen:
			return DUPLICATE_MEMBER
		seen.append(person_id)
		var error: StringName = person_error(state, person_id)
		if not error.is_empty():
			return error
	return LoadoutRules.error(state, pick.loadout)


## Why [param person_id] cannot go in [param state], or &"": known, on base, not out with
## another team (StaffRules.ON_EXPEDITION) and not injured. Someone who works in a room can go: they
## leave their post for good as the team departs (SendTeamCommand; owner, 2026-12-27).
static func person_error(state: GameState, person_id: StringName) -> StringName:
	var person: PersonState = state.staff.find_person(person_id)
	if person == null:
		return StaffRules.UNKNOWN_PERSON
	if not person.is_on_base(state.clock.tick):
		return StaffRules.NOT_ON_BASE
	if person_id in state.expeditions.away_ids():
		return StaffRules.ON_EXPEDITION
	if person.is_injured():
		return MEMBER_INJURED
	return &""


## True when [param person] could join a team in [param state] (person_error() is &"") and has no
## post in a room to leave.
static func is_free(state: GameState, person: PersonState) -> bool:
	if person == null or person.is_assigned():
		return false
	return person_error(state, person.id).is_empty()


## The people who could join a team in [param state] but would leave their post in a room, in
## roster order; only those of [param among] when it is not empty.
static func people_at_posts(state: GameState, among: Array[StringName] = []) -> Array[PersonState]:
	var found: Array[PersonState] = []
	for person: PersonState in state.staff.people:
		if not person.is_assigned() or not (among.is_empty() or person.id in among):
			continue
		if person_error(state, person.id).is_empty():
			found.append(person)
	return found


## The free people (is_free()) of [param state], in roster order.
static func free_people(state: GameState) -> Array[PersonState]:
	var found: Array[PersonState] = []
	for person: PersonState in state.staff.people:
		if is_free(state, person):
			found.append(person)
	return found


## Why [param pick] cannot go through the open wormhole of [param state] now, or &"": the gate
## rules, the team rules, a Salvage target that is recoverable on the world
## (a Salvage with no target searches), and a world with no Beyond condition (M13-02: only the
## Drone can go).
static func send_error(state: GameState, pick: TeamPick) -> StringName:
	var error: StringName = gate_error(state)
	if not error.is_empty():
		return error
	error = team_error(state, pick)
	if not error.is_empty():
		return error
	error = target_error(state, state.gate.connected_world_id, pick)
	if not error.is_empty():
		return error
	return LoadoutRules.beyond_error(state, state.gate.connected_world_id)


## Why the Salvage target of [param pick] on [param world] is refused in [param state], or &"".
static func target_error(state: GameState, world: StringName, pick: TeamPick) -> StringName:
	if pick.target_id.is_empty():
		return &""
	if PurposeRules.of_pick(state, pick) != ExpeditionState.Purpose.SALVAGE:
		return &""
	if not state.worlds.targets.is_recoverable(world, pick.target_id):
		return NOT_RECOVERABLE
	return &""


## Ticks the open wormhole could still stay open in [param state]: the lesser of its time
## limit and its charge (stored energy against the drain less live charging); 0 unless open.
static func open_ticks_left(state: GameState) -> int:
	var by_time: int = GateQueries.open_ticks_left(state)
	if by_time <= 0:
		return 0
	var net_mw: float = PowerRules.charge_mw(state) - PowerRules.drain_mw(state)
	if net_mw >= 0.0:
		return by_time
	var by_charge: int = floori(state.power.stored_mwh / (-net_mw / PowerMath.TICKS_PER_HOUR))
	return mini(by_time, by_charge)


## The facts the run of [param state] rolls its risks against: the world's, with the biohazard
## one step lower with Toxin resistance (B06). Knowing less never makes a trip harder (M12-02,
## location-record.md section 2): the blind run of M4c-22 is gone.
static func risk_facts(state: GameState) -> WorldFacts:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, state.expedition.world_id)
	var resistant: bool = ResearchPerks.has(state, XenoPerks.TOXIN_RESISTANCE)
	if facts == null or not resistant or facts.biohazard == WorldDef.Biohazard.NONE:
		return facts
	var copy: WorldFacts = _copy(facts)
	copy.biohazard = (facts.biohazard - 1) as WorldDef.Biohazard
	return copy


static func _copy(facts: WorldFacts) -> WorldFacts:
	var copy := WorldFacts.new()
	for property: Dictionary in facts.get_property_list():
		var usage: int = property["usage"]
		var name: String = property["name"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			copy.set(name, facts.get(name))
	return copy
