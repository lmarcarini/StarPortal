class_name CriticalRules
extends RefCounted
## Critical injuries (owner, 2026-12-28): how a person is lost for good away from the base. A
## serious injury turns critical when the world's threat is High, or when the person was seriously
## hurt already; with a medic on the team (ExpeditionFieldDay.softened) or Field medicine there is
## no serious injury to turn. A critical person dies InjuryRules.CRITICAL_DAYS later unless they are
## home by then, and once home heals as from a serious injury (InjuryRules.recover). The dead stay
## with their team, doing nothing, until the trip ends and they leave the roster. Without the Ring
## radio nobody can order the team home, so it comes through by itself as soon as the base opens a
## portal to it. Mutates: call only from SimSystem.tick().
## Bible: docs/content/m3-beyond-the-ring.md section 4 (Critical injuries)

## Outcome of a failed check that left someone critical (TripPage days, the Log).
const OUTCOME: String = "critical"


## True when a serious injury to [param person] on a world of [param facts] is critical.
static func turns_critical(person: PersonState, facts: WorldFacts) -> bool:
	if person.injury >= PersonState.Injury.SERIOUS:
		return true
	return facts != null and ThreatRules.highest_level(facts) == ThreatRules.Level.HIGH


## The members of [param plan]'s team in critical condition, in team order.
static func critical(state: GameState, plan: ExpeditionState) -> Array[PersonState]:
	return TeamHealth.living(state, plan).filter(
		func(person: PersonState) -> bool: return person.injury == PersonState.Injury.CRITICAL
	)


## One tick away for the critical members of [param plan]'s team: whoever runs out of time dies.
## Returns false when that leaves nobody alive.
static func tick(state: GameState, plan: ExpeditionState) -> bool:
	for person: PersonState in critical(state, plan):
		person.recovery_left = maxi(0, person.recovery_left - 1)
		if person.recovery_left == 0:
			person.injury = PersonState.Injury.DEAD
	return not TeamHealth.living(state, plan).is_empty()


## True when [param plan]'s team brings a critical member home by itself: the base has no Ring
## radio to order it with, and holds a portal open to its world.
static func comes_home(state: GameState, plan: ExpeditionState) -> bool:
	if plan.mode != ExpeditionState.Mode.AWAY or not ExpeditionRescue.comes_unhailed(state):
		return false
	return not critical(state, plan).is_empty()


## The members of [param plan]'s team who died away, by person id.
static func dead(state: GameState, plan: ExpeditionState) -> Array[StringName]:
	var found: Array[StringName] = []
	for person_id: StringName in plan.member_ids():
		var person: PersonState = state.staff.find_person(person_id)
		if person != null and person.injury == PersonState.Injury.DEAD:
			found.append(person_id)
	return found


## Takes [param deceased] off the roster at the end of a trip to [param world], posting
## member_deceased for each.
static func remove(state: GameState, deceased: Array[StringName], world: StringName) -> void:
	for person_id: StringName in deceased:
		state.events.post(&"member_deceased", [state.staff.find_person(person_id).name, world])
		state.staff.remove_person(person_id)
