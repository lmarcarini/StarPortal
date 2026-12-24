class_name ExpeditionRescue
extends RefCounted
## A team in trouble and the rescue (docs/content/m3-beyond-the-ring.md section 4; talk only
## through an open gate, interface-rethink.md section 4), run by ExpeditionSystem. Trouble
## (a missed day) makes the team call the base (GateSystem opens its incoming wormhole) and
## opens a WINDOW_DAYS window; past its time plus a grace, unheard, it is overdue. Signal T-1
## (or Come through) on a wormhole open to the world brings the team to the Ring SIGNAL_TICKS
## later; closing it before fails the Signal. Without the Ring radio (S18) nobody can be hailed:
## the team comes through as soon as the base holds a wormhole open to its world.
## On arrival each member rolls to have survived (SurvivalRules): the deceased leave the
## roster (Confidence -3 each), the rest come home; if nobody survived there is no answer and
## the team is lost, as when the window runs out (the whole team leaves, Confidence -10). Call only
## from SimSystem.tick(). Events: team_distress(world id), team_overdue(world id),
## rescue_signal_failed(world id),
## member_deceased(name, world id), team_rescued(world id, survivors), team_lost(world id,
## reason).
## Bible: docs/content/m3-beyond-the-ring.md section 4

## Days the rescue window stays open.
const WINDOW_DAYS: int = 3
## Minutes (ticks) from the Signal until the team reaches the Ring.
const SIGNAL_TICKS: int = 15
## Why a team is lost: the window ran out, or nobody answered the Signal.
const LOST_WINDOW: StringName = &"window"
const LOST_NO_ANSWER: StringName = &"no_answer"


## The tick [param plan]'s rescue window closes at.
static func window_end_tick(plan: ExpeditionState) -> int:
	return plan.missed_tick + WINDOW_DAYS * TimeMath.TICKS_PER_DAY


## The team of [param state] missed the check-in due now: the rescue window opens, the game
## pauses and is slowed (awaiting_answer) until a Signal is given.
static func miss(state: GameState) -> void:
	var plan: ExpeditionState = state.expedition
	plan.mode = ExpeditionState.Mode.MISSING
	plan.recalled = false
	plan.coming_home = false
	plan.missed_tick = state.clock.tick
	plan.signal_tick = -1
	plan.calling = true
	state.events.post(&"team_distress", [plan.world_id])


## One tick of an open rescue window in [param state]: a waiting Signal fails if the wormhole
## to the world closed and brings the team to the Ring once due; with no Signal waiting, the
## window running out loses the team. [param rng] is the expedition's seeded generator.
static func tick(state: GameState, rng: RandomNumberGenerator) -> void:
	var plan: ExpeditionState = state.expedition
	if plan.signal_tick < 0 and _comes_unhailed(state):
		plan.signal_tick = state.clock.tick
		state.events.post(&"rescue_signal_sent", [plan.world_id])
		return
	if plan.signal_tick < 0:
		_check_overdue(state)
		if state.clock.tick >= window_end_tick(plan):
			lose_team(state, LOST_WINDOW)
		return
	if not is_open_to_team(state):
		plan.signal_tick = -1
		state.events.post(&"rescue_signal_failed", [plan.world_id])
		return
	if state.clock.tick >= plan.signal_tick + SIGNAL_TICKS:
		_arrive(state, rng)


## True when the missing team sees the base's own wormhole open and comes through without a word:
## the base has no Ring radio to hail it with.
static func _comes_unhailed(state: GameState) -> bool:
	var radio: bool = ResearchPerks.has(state, ResearchPerks.RING_RADIO)
	return not radio and not state.gate.is_incoming_lock() and is_open_to_team(state)


## A team in trouble that has not been heard since and is past its time plus the grace is
## overdue: posted once (team_overdue).
static func _check_overdue(state: GameState) -> void:
	var plan: ExpeditionState = state.expedition
	if plan.overdue or plan.calling or plan.heard_tick >= plan.missed_tick:
		return
	if (
		state.clock.tick
		< maxi(TeamContactRules.due_tick_of(plan), plan.missed_tick) + TeamContactRules.GRACE_TICKS
	):
		return
	plan.overdue = true
	state.events.post(&"team_overdue", [plan.world_id])


## True when [param state]'s wormhole is open to the missing team's world.
static func is_open_to_team(state: GameState) -> bool:
	return (
		state.gate.mode == GateState.RingMode.LOCKED
		and state.gate.connected_world_id == state.expedition.world_id
	)


## Loses the whole team of [param state] for [param reason]: the whole team leaves the roster,
## team_lost is posted and the plan clears. A call still ringing ends (team_call_missed).
static func lose_team(state: GameState, reason: StringName) -> void:
	var plan: ExpeditionState = state.expedition
	var world_id: StringName = plan.world_id
	_stop_ringing(state, plan)
	TripPages.close(state, plan, "lost")
	for person_id: StringName in plan.member_ids():
		state.staff.remove_person(person_id)
	plan.clear()
	_end_team_call(state, world_id)
	state.events.post(&"team_lost", [world_id, reason])


## Ends the unanswered call of [param plan]'s team, if it is the one ringing at the Ring: there is
## nobody left to answer. Another team's or a faction's call is left alone.
static func _stop_ringing(state: GameState, plan: ExpeditionState) -> void:
	var ringing: bool = state.gate.incoming_faction == TeamContactRules.TEAM_CALLER
	if ringing and state.gate.has_incoming() and state.expeditions.caller() == plan:
		TeamContactRules.ignore_call(state)


## Closes the team's own call wormhole, from [param world], once it has nobody left to bring
## through; another team's call is left alone (M10-02).
static func _end_team_call(state: GameState, world: StringName) -> void:
	if TeamContactRules.is_team_call(state) and state.gate.connected_world_id == world:
		RingControl.close(state.gate)
		state.events.post(&"wormhole_closed", [&"call_ended"])


## The team reaches the Ring: survival rolls, then the deceased leave and the rest come home.
static func _arrive(state: GameState, rng: RandomNumberGenerator) -> void:
	var plan: ExpeditionState = state.expedition
	var members: Array[PersonState] = []
	for person_id: StringName in plan.member_ids():
		var person: PersonState = state.staff.find_person(person_id)
		if person != null:
			members.append(person)
	var days: int = (state.clock.tick - plan.missed_tick) / TimeMath.TICKS_PER_DAY
	var facts: WorldFacts = ExpeditionRules.risk_facts(state)
	if facts == null:
		facts = WorldFacts.new()
	var deceased: Array[StringName] = SurvivalRules.roll(members, facts, days, rng)
	if deceased.size() >= members.size():
		lose_team(state, LOST_NO_ANSWER)
		return
	var world_id: StringName = plan.world_id
	TripPages.close_with(state, plan, "rescued", {}, deceased)
	for person_id: StringName in deceased:
		state.events.post(&"member_deceased", [state.staff.find_person(person_id).name, world_id])
		state.staff.remove_person(person_id)
	plan.clear()
	_end_team_call(state, world_id)
	state.events.post(&"team_rescued", [world_id, members.size() - deceased.size()])
