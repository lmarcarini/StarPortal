class_name FieldTrouble
extends RefCounted
## When trouble strikes a team away, and the leader's call about it (owner, 2026-12-28: an open
## portal should mean more safety). The event of a field day happens at an hour of that day nobody
## knows; what it did shows at the day's end. With the Ring radio (S18) and the base's own wormhole
## open to the team's world, the team gets on with the day's risky work while the base listens: the
## event comes after WATCH_TICKS, and if it goes wrong the leader calls before anyone is hurt. The
## player has them wait it out (a day more), leave it (the day is wasted) or come home now; a call
## that ends with no order leaves the team to its luck. An event that would cut the team off
## (Setback.MISSED) waits the same way until the day ends, so a portal opened in time still saves
## them. Mutates: call only from SimSystem.tick() or Command.apply().
## Bible: docs/content/m3-beyond-the-ring.md section 4 (Trouble during the day)

## The conversation of the leader's call.
const CONVERSATION: StringName = &"conv_team_trouble"
## Event posted when a tracked team (S24) is cut off, with its world id.
const EVENT: StringName = &"team_in_trouble"
## The event of a day comes this long after the day begins, at the earliest (6 hours) ...
const FIRST_TICKS: int = 6 * 60
## ... and within this many ticks after that (12 hours).
const SPAN_TICKS: int = 12 * 60
## How long the portal is open to a team before the event comes under the base's eyes.
const WATCH_TICKS: int = 30


## The tick the field day [param plan]'s team is in began.
static func day_start(plan: ExpeditionState) -> int:
	return plan.next_day_end_tick() - TimeMath.TICKS_PER_DAY


## The tick today's event comes at with the portal closed: the same every time it is asked.
static func strikes_at(plan: ExpeditionState) -> int:
	var day: String = "%d/%d/%d" % [plan.number, plan.departed_tick, plan.day_results.size()]
	return day_start(plan) + FIRST_TICKS + hash(day) % SPAN_TICKS


## True when today's event of [param plan]'s team has not happened yet and comes now.
static func is_due(state: GameState, plan: ExpeditionState) -> bool:
	if plan.mode != ExpeditionState.Mode.AWAY or plan.coming_home:
		return false
	if not plan.today.is_empty() or plan.trouble != null:
		return false
	return state.clock.tick >= strikes_at(plan) or _is_watched(state, plan)


## True when the leader of [param plan]'s team can call the base now: the base has the Ring radio
## and holds its own wormhole open to their world, and nobody else is talking.
static func can_call(state: GameState, plan: ExpeditionState) -> bool:
	if plan.scripted or plan.coming_home or plan.mode != ExpeditionState.Mode.AWAY:
		return false
	if state.conversations.active != null:
		return false
	return TeamContactRules.can_hail_team(state) and TeamContactRules.talk_target(state) == plan


## True when a failed check costing [param cost] (as it would land) waits instead of landing now.
static func is_held(state: GameState, plan: ExpeditionState, cost: FieldEventDef.Setback) -> bool:
	if cost == FieldEventDef.Setback.WASTED:
		return false
	return cost == FieldEventDef.Setback.MISSED or can_call(state, plan)


## Holds [param trouble] over [param plan]'s team; the base knows at once with the Health tracker.
static func hold(state: GameState, plan: ExpeditionState, trouble: HeldTrouble) -> void:
	plan.trouble = trouble
	if TeamHealth.in_trouble(state, plan):
		state.events.post(EVENT, [plan.world_id])


## One tick of the trouble of [param plan]'s team, if any: the leader calls as soon as they can, and
## the setback lands once the call has ended with no order, or at once when they cannot call (an
## event that cuts them off waits for the portal until the day ends).
static func tick(state: GameState, plan: ExpeditionState) -> void:
	if plan.trouble == null or _is_calling(state, plan):
		return
	if plan.trouble.called:
		land(state, plan)
	elif can_call(state, plan):
		_call(state, plan)
	elif plan.trouble.setback != FieldEventDef.Setback.MISSED:
		land(state, plan)


## The setback held over [param plan]'s team lands: today's result is known.
static func land(state: GameState, plan: ExpeditionState) -> void:
	var trouble: HeldTrouble = plan.trouble
	plan.trouble = null
	plan.today = ExpeditionFieldDay.land(state, trouble)


## The base told [param plan]'s team to leave it: the day is wasted and nobody is hurt.
static func leave_it(state: GameState, plan: ExpeditionState) -> void:
	if plan.trouble == null:
		return
	plan.trouble.setback = FieldEventDef.Setback.WASTED
	land(state, plan)


static func _is_watched(state: GameState, plan: ExpeditionState) -> bool:
	if not can_call(state, plan):
		return false
	var since: int = maxi(state.gate.lock_started_tick, day_start(plan))
	return state.clock.tick - since >= WATCH_TICKS


static func _is_calling(state: GameState, plan: ExpeditionState) -> bool:
	var active: ActiveConversation = state.conversations.active
	return active != null and active.conversation == CONVERSATION and active.world == plan.world_id


static func _call(state: GameState, plan: ExpeditionState) -> void:
	plan.trouble.called = true
	TeamContactRules.hear(state)
	state.events.post(&"team_called", [plan.world_id])
	if ConversationRules.start(state, CONVERSATION, &"wormhole", plan.world_id):
		var voice: String = TeamVoice.of(state, plan)
		state.conversations.active.voice = TeamVoice.about(voice, plan.trouble.event_id)
