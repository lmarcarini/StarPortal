class_name MissionOrderSystem
extends SimSystem
## Runs a mission order each tick, after GateSystem (M4.9-12): WAIT_CHARGE dials once the charge is
## there; DIALLING waits for the lock (a failed dial fails the order); SENDING sends the team picked
## with the order; CLOSING closes the wormhole a few ticks later, once the team is through. A
## refusal mid-order stops it (mission_order_failed with the reason). The slow reasons are those of
## a manual dial; the gate is never operated by an order, so they end with the dial.
## M16-07: the team is called to the Gate Room with the order and the gate is dialled only once
## all of them are there (MusterRules.gathered); a failed order releases the team.
## Bible: docs/content/interface-rethink.md section 4 (Gate, A mission order); base-3d.md section 8


## Returns &"mission_order".
func get_id() -> StringName:
	return &"mission_order"


## Moves the running order on.
func tick(state: GameState) -> void:
	var order: MissionOrder = state.expeditions.order
	match order.phase:
		MissionOrder.Phase.WAIT_CHARGE:
			try_dial(state)
		MissionOrder.Phase.DIALLING:
			_after_dial(state)
		MissionOrder.Phase.SENDING:
			_send(state)
		MissionOrder.Phase.CLOSING:
			_close(state)


## Dials the order's address when the gate is idle and the charge is there.
static func try_dial(state: GameState) -> void:
	var order: MissionOrder = state.expeditions.order
	if state.gate.mode != GateState.RingMode.IDLE or state.gate.has_incoming():
		return
	if state.power.stored_mwh < MissionOrderRules.charge_needed(state, order.address):
		return
	if not MusterRules.gathered(state, order.pick.ids()):
		return
	var dial: DialCommand = DialCommand.create(order.address)
	var check: CommandResult = dial.validate(state)
	if not check.is_ok:
		fail(state, check.error_code)
		return
	dial.apply(state)
	order.enter(MissionOrder.Phase.DIALLING, state.clock.tick)


## Ends the order as FAILED with [param why]; a wormhole it opened is closed unless its team
## already went through.
static func fail(state: GameState, why: StringName) -> void:
	var order: MissionOrder = state.expeditions.order
	if order.phase in [MissionOrder.Phase.SENDING, MissionOrder.Phase.DIALLING]:
		if state.gate.connected_world_id == order.world_id:
			_close_wormhole(state)
	if order.phase != MissionOrder.Phase.CLOSING:
		MusterRules.release(state, order.pick.ids())
	order.reason = why
	order.enter(MissionOrder.Phase.FAILED, state.clock.tick)
	state.events.post(&"mission_order_failed", [order.world_id, String(why)])


static func _after_dial(state: GameState) -> void:
	var order: MissionOrder = state.expeditions.order
	if state.gate.mode == GateState.RingMode.DIALING:
		return
	if (
		state.gate.mode == GateState.RingMode.LOCKED
		and state.gate.connected_world_id == order.world_id
	):
		order.enter(MissionOrder.Phase.SENDING, state.clock.tick)
		_send(state)
		return
	fail(state, &"dial_failed")


static func _send(state: GameState) -> void:
	var send: SendTeamCommand = SendTeamCommand.create(state.expeditions.order.pick)
	var check: CommandResult = send.validate(state)
	if not check.is_ok:
		_close_wormhole(state)
		fail(state, check.error_code)
		return
	SendTeamCommand.depart_now(state, send.pick)
	state.expeditions.order.enter(MissionOrder.Phase.CLOSING, state.clock.tick)


static func _close(state: GameState) -> void:
	var order: MissionOrder = state.expeditions.order
	if state.clock.tick < order.phase_tick + MissionOrderRules.WALK_TICKS:
		return
	# It may have collapsed behind the team, and the Ring be open to another world by now.
	if state.gate.connected_world_id == order.world_id:
		_close_wormhole(state)
	order.enter(MissionOrder.Phase.DONE, state.clock.tick)
	state.events.post(&"mission_order_done", [order.world_id])


static func _close_wormhole(state: GameState) -> void:
	if state.gate.mode == GateState.RingMode.LOCKED and not state.gate.is_incoming_lock():
		RingControl.close(state.gate)
		state.events.post(&"wormhole_closed", [&"order"])
