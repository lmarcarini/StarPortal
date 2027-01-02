class_name TeamContactRules
extends RefCounted
## A team talks to the base only through an open gate (docs/content/interface-rethink.md
## section 4): the base hails it while holding a wormhole to its world, a team in trouble dials
## in and calls (an incoming friendly wormhole, no charge), and a team that neither returns
## nor calls by its time plus a grace is overdue. The base knows only what it last heard.
## Pure static rules; mutation only from commands and systems. Bible: as above;
## docs/content/m3-beyond-the-ring.md section 4.

## Orders on a hail, on a call for help, and (LEAVE_IT, TAKE_RISK) on a call about trouble
## (FieldTrouble).
enum Order { CARRY_ON, COME_HOME, STAY_LONGER, COME_THROUGH, HOLD_ON, LEAVE_IT, TAKE_RISK }

## The incoming_faction id of a team's own call.
const TEAM_CALLER: StringName = &"team"
## Ticks a returning team's wormhole stays open while it walks down the ramp.
const RETURN_TICKS: int = 5
## Grace after a team's return time before it is overdue (12 hours).
const GRACE_TICKS: int = 12 * 60
## The conversation a hail opens (its answers are the hail orders).
const HAIL_CONVERSATION: StringName = &"conv_team_hail"
## The conversation the team's answered call opens (its answers are the call orders).
const CALL_CONVERSATION: StringName = &"conv_team_distress"
## The speaker of team conversations: the team leader (named from the roster by the UI).
const LEADER_SPEAKER: StringName = &"speaker_team_leader"
## Saved names of the orders.
const ORDER_NAMES: Array[String] = [
	"carry_on", "come_home", "stay_longer", "come_through", "hold_on", "leave_it", "take_risk"
]


## The team the base talks to now (M10-03), or null: with the Ring locked, the team on its
## world (on a call too). A team is only ever reached on its own world. The team returned is
## GameState.expedition whenever it is not null (ExpeditionsState.focus).
static func talk_target(state: GameState) -> ExpeditionState:
	if state.gate.mode != GateState.RingMode.LOCKED:
		return null
	return state.expeditions.at_world(state.gate.connected_world_id)


## True when the base can hail a team (HAIL TEAM, M9-06): it has the Ring radio (S18), its own
## wormhole (not a call) is open and talk_target() finds a team.
static func can_hail_team(state: GameState) -> bool:
	if not ResearchPerks.has(state, ResearchPerks.RING_RADIO):
		return false
	return not state.gate.is_incoming_lock() and talk_target(state) != null


## True while the open wormhole is the team's answered call.
static func is_team_call(state: GameState) -> bool:
	return state.gate.is_incoming_lock() and state.gate.incoming_faction == TEAM_CALLER


## True when [param conversation] is a talk with a team: a hail, a team's own call, or its
## leader's call about trouble, a find or a first meeting.
static func is_team_talk(conversation: StringName) -> bool:
	var in_field: bool = (
		conversation in [HAIL_CONVERSATION, CALL_CONVERSATION] or FieldTrouble.is_call(conversation)
	)
	return in_field or FindCall.is_call(conversation) or FirstMeeting.is_meeting(conversation)


## The leader the base talks to: of the trip an open call is about (FindCall), else of the team
## out now; null when there is none. The next person speaks for a leader who died.
static func leader(state: GameState) -> PersonState:
	var active: ActiveConversation = state.conversations.active
	if active == null or active.trip == 0:
		var team: Array[PersonState] = TeamHealth.living(state, state.expedition)
		return null if team.is_empty() else team[0]
	var page: TripPage = TripPages.numbered(state, active.trip)
	for member: Dictionary in page.people if page != null else []:
		var person: PersonState = state.staff.find_person(StringName(str(member["id"])))
		if person != null:
			return person
	return null


## The name of the leader of the team the base talks to, or "" when no team is out.
static func leader_name(state: GameState) -> String:
	var person: PersonState = leader(state)
	return "" if person == null else person.name


## Records that the base heard from [param plan]'s team now (the team out now without one), and who
## was hurt.
static func hear(state: GameState, plan: ExpeditionState = state.expedition) -> void:
	plan.heard_tick = state.clock.tick
	plan.heard_days = plan.day_results.size()
	plan.heard_hurt = TeamHealth.hurt(state, plan)


## The tick the team is due home (departure, delay and its field days); -1 before it leaves.
static func due_tick_of(plan: ExpeditionState) -> int:
	if plan.departed_tick < 0:
		return -1
	return plan.departed_tick + plan.delay_ticks + plan.days() * TimeMath.TICKS_PER_DAY


## Which orders are open now: to a team AWAY on a hail, carry on, come home and stay longer; to
## a team MISSING, on its own call or on the base's wormhole to its world (HAIL TEAM, which
## replaces the Signal, M9-06), come through and hold on, until it is already coming through; to a
## team in trouble, on either Ring, wait it out, leave it, come home and take the risk; else
## none.
static func open_orders(state: GameState) -> Array[Order]:
	var plan: ExpeditionState = talk_target(state)
	if plan == null:
		return []
	var missing: bool = plan.mode == ExpeditionState.Mode.MISSING
	if missing and plan.signal_tick >= 0:
		return []
	if missing and (is_team_call(state) or ExpeditionRescue.is_open_to_team(state)):
		return [Order.COME_THROUGH, Order.HOLD_ON]
	if plan.mode != ExpeditionState.Mode.AWAY:
		return []
	if plan.trouble != null and (can_hail_team(state) or is_team_call(state)):
		return [Order.STAY_LONGER, Order.LEAVE_IT, Order.COME_HOME, Order.TAKE_RISK]
	if can_hail_team(state):
		return [Order.CARRY_ON, Order.COME_HOME, Order.STAY_LONGER]
	return []


## Carries out [param order]: come home walks the team through this wormhole, stay longer adds
## a day (and lets trouble pass), leave it wastes the day, take the risk has the team go on
## (FieldTrouble rolls the check again on the next tick), come through brings it back now (the
## mission fails), hold on ends the call (the base dials later). Posts team_ordered. Called by
## OrderTeamCommand and TeamOrderEffect; acts on talk_target() and does nothing without one.
static func give_order(state: GameState, order: Order) -> void:
	var plan: ExpeditionState = talk_target(state)
	if plan == null:
		return
	match order:
		Order.COME_HOME:
			FieldTrouble.leave_it(state, plan)
			plan.recalled = true
			plan.coming_home = true
		Order.STAY_LONGER:
			plan.trouble = null
			plan.delay_ticks += TimeMath.TICKS_PER_DAY
			hang_up(state, plan)
		Order.LEAVE_IT:
			FieldTrouble.leave_it(state, plan)
			hang_up(state, plan)
		Order.TAKE_RISK:
			if plan.trouble != null:
				plan.trouble.risked = true
		Order.COME_THROUGH:
			plan.signal_tick = state.clock.tick
			state.events.post(&"rescue_signal_sent", [plan.world_id])
		Order.HOLD_ON:
			_close(state)
	state.events.post(&"team_ordered", [plan.world_id, ORDER_NAMES[order]])


## Ends the call of [param plan]'s team when it came through the team's own Ring: that Ring closes.
## The base's own wormhole stays open.
static func hang_up(state: GameState, plan: ExpeditionState) -> void:
	if is_team_call(state) and state.gate.connected_world_id == plan.world_id:
		_close(state)


## The team calls: an incoming friendly wormhole from its world waits for an answer, which starts
## [param conversation] (its call for help without one).
static func start_call(state: GameState, conversation: StringName = &"") -> void:
	var gate: GateState = state.gate
	gate.incoming_faction = TEAM_CALLER
	gate.incoming_conversation = conversation
	gate.incoming_until_tick = state.clock.tick + state.balance.incoming_answer_minutes
	state.events.post(&"incoming_wormhole", [TEAM_CALLER])


## The base answers the call of the calling team (ExpeditionsState.caller): the Ring locks to
## its world at no charge. Does nothing when that team is no longer out, or in trouble no more.
static func answer_call(state: GameState) -> void:
	var plan: ExpeditionState = state.expeditions.caller()
	var in_trouble: bool = state.gate.incoming_conversation == FieldTrouble.RING_CONVERSATION
	if plan == null or (in_trouble and plan.trouble == null):
		state.expeditions.caller_number = 0
		state.gate.clear_incoming()
		return
	RingControl.answer_incoming(state.gate, plan.world_id, state.clock.tick)
	plan.calling = false
	state.expeditions.caller_number = 0
	if in_trouble:
		FieldTrouble.talk(state, plan, FieldTrouble.RING_CONVERSATION, &"incoming")
		return
	hear(state)
	state.events.post(&"team_called", [plan.world_id])
	if ConversationRules.start(state, CALL_CONVERSATION, &"incoming", plan.world_id):
		state.conversations.active.voice = TeamVoice.of(state, plan)


## The team comes home through its own friendly wormhole: the Ring opens as an answered
## incoming lock from [param world] (no charge). Only a call of its own may be ringing. Does
## nothing while a wormhole is open or a dial runs.
static func open_return(state: GameState, world: StringName) -> void:
	var gate: GateState = state.gate
	if gate.mode != GateState.RingMode.IDLE:
		return
	gate.incoming_faction = TEAM_CALLER
	gate.incoming_conversation = &""
	gate.incoming_until_tick = state.clock.tick
	RingControl.answer_incoming(gate, world, state.clock.tick)
	state.events.post(&"team_arriving", [world])


## True when a returning team's wormhole has been open long enough and should close: no team
## is out on its world any more.
static func return_done(state: GameState) -> bool:
	return (
		is_team_call(state)
		and not state.expeditions.is_out_at(state.gate.connected_world_id)
		and state.clock.tick - state.gate.lock_started_tick >= RETURN_TICKS
	)


## True when [param plan] needs the Ring and waits for it (M10-02): a team away whose field day
## is due (or a team in trouble that wants to call) while the Ring is linked or busy.
static func is_waiting(state: GameState, plan: ExpeditionState) -> bool:
	var gate: GateState = state.gate
	if plan.mode == ExpeditionState.Mode.MISSING:
		var busy: bool = gate.mode != GateState.RingMode.IDLE or gate.has_incoming()
		return plan.calling and busy and state.expeditions.caller() != plan
	if plan.is_at_ring():
		var called: bool = state.clock.tick >= plan.call_tick
		return called and gate.mode == GateState.RingMode.LOCKED
	var due: bool = plan.mode == ExpeditionState.Mode.AWAY and not plan.coming_home
	due = due and state.clock.tick >= plan.next_day_end_tick()
	return due and (gate.mode == GateState.RingMode.LOCKED or gate.has_incoming())


## Nobody answered the calling team's call: it stops calling and waits.
static func ignore_call(state: GameState) -> void:
	state.gate.clear_incoming()
	var plan: ExpeditionState = state.expeditions.caller()
	state.expeditions.caller_number = 0
	if plan == null:
		return
	plan.calling = false
	state.events.post(&"team_call_missed", [plan.world_id])


static func _close(state: GameState) -> void:
	RingControl.close(state.gate)
	state.events.post(&"wormhole_closed", [&"call_ended"])
