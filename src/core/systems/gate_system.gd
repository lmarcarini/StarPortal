class_name GateSystem
extends SimSystem
## Runs CAIRN's Ring each tick, after PowerSystem: resolves a dial once its seals have engaged
## for [member BalanceConfig.dial_duration_ticks] ticks, and closes an open wormhole when it
## times out, the capacitors run empty or strain makes it collapse (InstabilityRules).
## Reads the transient balance and galaxy on the state.
## [br][br]
## Timing: the Simulation advances the clock after every system has ticked, so the tick
## being run ends at clock tick + 1. A dial that started at tick S has engaged its seals
## through ticks S .. S + duration - 1 and resolves as tick S + duration begins; a lock
## opened at tick L drains through ticks L .. L + max_open_ticks - 1 and closes at
## L + max_open_ticks. Every outcome takes the same time, so timing reveals nothing.
## [br][br]
## The gate never writes the speed (slow reasons retired 2026-12-12: the player's speed is the
## only speed; full-screen moments hold the clock).
## [br][br]
## Posts dial_resolved(outcome, address key), address_book_changed() and
## wormhole_closed(reason), reason &"timeout", &"power" or &"unstable"; a dial_resolved event
## carries nothing but the outcome and the address key.
## Bible: gate-and-address-spec.md#dialing-outcomes-and-energy,
## gate-and-address-spec.md#the-dial-console (Address Book),
## game-design.md#time-real-time-with-pause ,
## gate-and-address-spec.md#the-dialing-sequence-and-an-open-wormhole,
## technical-architecture.md#simulation-clock-and-commands

## Close reason when the wormhole reached its maximum open time.
const REASON_TIMEOUT: StringName = &"timeout"
## Close reason when the open wormhole drained the capacitors empty.
const REASON_POWER: StringName = &"power"
## Notice reason when an incoming wormhole activates the Ring (it never pauses the game).
const INCOMING_NOTICE: StringName = &"incoming_wormhole"


## Returns the system id, &"gate".
func get_id() -> StringName:
	return &"gate"


## Resolves a dial that has finished engaging, or closes a lock that must close. A dial that
## resolves into a lock is not checked for closing until the next tick.
func tick(state: GameState) -> void:
	assert(state.balance != null and state.galaxy != null, "GateSystem: no balance or galaxy")
	if state.balance == null or state.galaxy == null:
		return
	var end_tick: int = state.clock.tick + 1
	match state.gate.mode:
		GateState.RingMode.IDLE:
			_run_incoming(state)
		GateState.RingMode.DIALING:
			if end_tick - state.gate.dial_started_tick >= state.balance.dial_duration_ticks:
				_resolve(state, end_tick)
		GateState.RingMode.LOCKED:
			var home: bool = TeamContactRules.return_done(state)
			if home or StrangerRules.is_done(state):
				RingControl.close(state.gate)
				state.events.post(&"wormhole_closed", [&"team_home" if home else &"timeout"])
				return
			var reason: StringName = _close_reason(state, end_tick)
			if not reason.is_empty():
				RingControl.close(state.gate)
				state.events.post(&"wormhole_closed", [reason])


## The daily roll of a stranger's call (StrangerRules).
func on_day(state: GameState) -> void:
	if state.galaxy != null:
		StrangerRules.on_day(state)


## A call nobody settled: a people's or a team's call for help is ignored, the rest settle by
## themselves (IncomingCalls: a team coming home, a raid, a stranger).
func _time_out(state: GameState) -> void:
	var asks: bool = state.gate.incoming_conversation.is_empty()
	asks = asks or state.conversation_defs.has(state.gate.incoming_conversation)
	if asks:
		IncomingRules.ignore(state)
	else:
		IncomingCalls.resolve(state)


## Resolves the dial in progress at [param end_tick]: spends the outcome's cost, logs the
## attempt, marks a reached world LOCKED, posts dial_resolved, then records the dial in the
## Address Book (the world only on a lock) and posts address_book_changed. A Blocked dial then
## delivers the documents that wait for it.
func _resolve(state: GameState, end_tick: int) -> void:
	var gate: GateState = state.gate
	var breaching: bool = ResearchPerks.has(state, ResearchPerks.RING_BREACHING)
	var answer: Dictionary = DialResolver.resolve(gate.current_address, state.galaxy, breaching)
	var outcome: DialOutcome.Kind = answer["outcome"]
	var cost: float = EnergyMath.dial_cost_mwh(gate.lock_energy_mwh, outcome, state.balance)
	state.power.stored_mwh = maxf(state.power.stored_mwh - cost, 0.0)
	var entry := DialLogEntry.new()
	entry.tick = end_tick
	entry.address = GateAddress.from_dict(gate.current_address.to_dict())
	entry.outcome = outcome
	entry.energy_spent_mwh = cost
	entry.world_id = answer["world_id"]
	RingControl.finish_dial(gate, entry)
	if DialOutcome.is_lock(outcome):
		gate.steadiness = ControlRoomRules.steadiness(state)
		WorldProgress.raise_status(state, entry.world_id, WorldsState.WorldStatus.LOCKED)
	state.events.post(&"dial_resolved", [outcome as int, entry.address.key()])
	state.address_book.record_dial(entry)
	state.events.post(&"address_book_changed", [])
	if outcome == DialOutcome.Kind.BLOCKED:
		DocumentDelivery.deliver_blocked_documents(state, entry.world_id, state.document_defs)


## Returns why the open wormhole closes as [param end_tick] begins, or &"" when it stays open.
## Power is checked first: the capacitors are empty (docs/content/m2-base.md section 3).
func _close_reason(state: GameState, end_tick: int) -> StringName:
	if state.power.stored_mwh <= 0.0 and not state.gate.is_incoming_lock():
		return REASON_POWER
	if end_tick - state.gate.lock_started_tick >= GateQueries.max_open_ticks(state):
		return REASON_TIMEOUT
	if InstabilityRules.is_collapsing_at(state, end_tick):
		return InstabilityRules.REASON
	return &""


## While IDLE: an incoming wormhole that waited too long is ignored; with none waiting and no
## conversation running, a team in trouble calls first (TeamContactRules; the first of
## ExpeditionsState.next_caller when several are, M10-02), else the oldest
## pending incoming contact activates the Ring from the far
## side for incoming_answer_minutes and posts a notice (no pause).
func _run_incoming(state: GameState) -> void:
	var gate: GateState = state.gate
	if gate.has_incoming():
		if state.clock.tick >= gate.incoming_until_tick:
			_time_out(state)
		return
	if state.conversations.active != null or IncomingCalls.is_jammed(state):
		return
	var caller: ExpeditionState = state.expeditions.next_caller()
	if caller != null:
		state.expeditions.caller_number = caller.number
		TeamContactRules.start_call(state)
		state.events.post(&"notice_posted", [INCOMING_NOTICE])
		return
	var index: int = ContactRules.next_pending(state, &"incoming")
	if index < 0:
		return
	var contact: PendingContact = state.factions.pending[index]
	state.factions.pending.remove_at(index)
	gate.incoming_faction = contact.faction
	gate.incoming_conversation = contact.conversation
	# One tick is one minute.
	gate.incoming_until_tick = state.clock.tick + state.balance.incoming_answer_minutes
	state.events.post(&"incoming_wormhole", [contact.faction])
	state.events.post(&"notice_posted", [INCOMING_NOTICE])
