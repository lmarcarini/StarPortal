class_name TeamReturn
extends RefCounted
## A team comes home (docs/content/m3-beyond-the-ring.md section 4): it dials the base like any
## caller, and walks through if the Shutter is open when the eighth seal locks (IncomingCalls).
## A closed Shutter keeps it out: it waits at the far Ring, its injured get worse, and it calls
## again RETRY_TICKS later (owner, 2026-12-30). The base's own wormhole to its world lets it
## through without a call. Then it brings back what ExpeditionReturns gives, its trip page closes
## and its leader calls when something important came home. ExpeditionSystem runs the waiting
## teams. Mutates: call only from Command.apply() or SimSystem.tick().
## Bible: docs/content/interface-rethink.md section 4 (Gate, Incoming calls)

## GateState.incoming_conversation of a team coming home (its call for help has none, one
## about trouble FieldTrouble.RING_CONVERSATION).
const CALL: StringName = &"team_return"
## Minutes a team shut out waits before it calls again (6 hours).
const RETRY_TICKS: int = 6 * 60
## Event posted when a closed Shutter keeps a team out: (world id).
const SHUT_OUT_EVENT: StringName = &"team_shut_out"


## [param plan]'s team is ready to come home: it dials now, or as soon as the Ring is free.
static func start(state: GameState, plan: ExpeditionState) -> void:
	plan.call_tick = state.clock.tick
	_knock(state, plan)


## One tick of [param plan]'s team at the far Ring: its critical members run out of time, then it
## comes through a wormhole open to its world, or dials when it is time.
static func tick(state: GameState, plan: ExpeditionState) -> void:
	if not CriticalRules.tick(state, plan):
		ExpeditionRescue.lose_team(state, ExpeditionRescue.LOST_NO_ANSWER)
		return
	_knock(state, plan)


static func _knock(state: GameState, plan: ExpeditionState) -> void:
	if ExpeditionRescue.is_open_to_team(state):
		come_through(state, plan)
		return
	if state.clock.tick < plan.call_tick or not IncomingCalls.is_ring_free(state):
		return
	state.expeditions.caller_number = plan.number
	IncomingCalls.ring(state, TeamContactRules.TEAM_CALLER, CALL)


## The Shutter was closed on [param plan]'s call: the injured get one step worse and the team
## calls again later (a team in trouble too).
static func shut_out(state: GameState, plan: ExpeditionState) -> void:
	state.gate.clear_incoming()
	state.expeditions.caller_number = 0
	plan.calling = false
	plan.call_tick = state.clock.tick + RETRY_TICKS
	plan.shut_out += 1
	for person: PersonState in TeamHealth.living(state, plan):
		if person.injury == PersonState.Injury.LIGHT:
			InjuryRules.injure(person, PersonState.Injury.SERIOUS)
		elif person.injury == PersonState.Injury.SERIOUS:
			InjuryRules.injure(person, PersonState.Injury.CRITICAL)
	state.events.post(SHUT_OUT_EVENT, [plan.world_id])


## Brings [param plan]'s team home through the Ring, which opens for it if it is not open.
static func come_through(state: GameState, plan: ExpeditionState) -> void:
	var before: ExpeditionState = state.expeditions.acting
	state.expeditions.acting = plan
	state.expeditions.caller_number = 0
	_come_home(state, plan)
	state.expeditions.acting = before


static func _come_home(state: GameState, plan: ExpeditionState) -> void:
	var world_id: StringName = plan.world_id
	var purpose: int = plan.purpose
	var number: int = plan.number
	var scripted: bool = plan.scripted
	var team: Array[String] = ExpeditionSystem.team_names(state)
	var had: TripFinds.Before = TripFinds.before(state, world_id)
	var page: TripPage = TripPages.open_page(state, number)
	var found: Array[StringName] = []
	var added: Dictionary = {}
	var success: bool = false
	if plan.day_results.size() >= plan.days():
		var rng: RandomNumberGenerator = state.random.stream(ExpeditionSystem.ID)
		success = ExpeditionReturns.apply(state, rng, found, added)
		SpecimenRules.add(state, world_id)
	var brought: Array[Dictionary] = TripFinds.since(state, world_id, had)
	if page != null:
		page.brought = brought
	var summary: Dictionary = {
		"purpose": purpose,
		"success": success,
		"early": plan.coming_home,
		"team": team,
		"days": plan.day_results.size(),
		"specimens": _specimens(brought),
		"found": found,
		"shut_out": plan.shut_out,
	}
	TripPages.close(state, plan, _page_outcome(success, plan.coming_home), added)
	CriticalRules.remove(state, CriticalRules.dead(state, plan), world_id)
	MusterRules.come_back(state, plan.member_ids())
	plan.clear()
	TeamContactRules.open_return(state, world_id)
	state.events.post(ExpeditionSystem.RETURNED_EVENT, [world_id, purpose, success, team])
	state.events.post(&"team_debrief", [world_id, summary])
	var met: bool = success and FirstMeeting.ring(state, world_id, purpose, number)
	if not scripted and not met:
		FindCall.ring(state, page)
	_end_prologue(state, world_id)


static func _end_prologue(state: GameState, world_id: StringName) -> void:
	if state.flags.get(ExpeditionSystem.PROLOGUE_FLAG, false) != true:
		state.flags[ExpeditionSystem.PROLOGUE_FLAG] = true
		state.events.post(ExpeditionSystem.PROLOGUE_EVENT, [world_id])


## The trip page's outcome of a return: "early" when called home, else "success" or "failed".
static func _page_outcome(success: bool, early: bool) -> String:
	if early:
		return "early"
	return "success" if success else "failed"


## How many specimens are among [param brought].
static func _specimens(brought: Array[Dictionary]) -> int:
	var count: int = 0
	for find: Dictionary in TripFinds.of_kind(brought, TripFinds.SPECIMENS):
		count += type_convert(find["n"], TYPE_INT)
	return count
