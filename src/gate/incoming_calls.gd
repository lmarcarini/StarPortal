class_name IncomingCalls
extends RefCounted
## What happens when a wormhole that is ringing the Ring locks its eighth seal: with the Shutter
## open whoever dialled is through, with it closed they are shut out. The caller is a team of
## ours (its return or its call for help), a people, a raid or a stranger; the base sees the same
## alarm for all of them. While GateState.staged_calls is set the portal view plays the seals and
## ends the call (ResolveIncomingCommand); without it (tests, tools) a return, a raid or a stranger
## is settled in the tick it dials, and a call waits for Answer or Ignore.
## Mutates: call only from Command.apply() or SimSystem.tick().
## Bible: docs/content/interface-rethink.md section 4 (Gate, Incoming calls)

## Event posted when a call ends: (opened, caller, world id).
const ENDED_EVENT: StringName = &"incoming_ended"
## Minutes a staged call waits for the portal view before it settles by itself.
const STAGED_TICKS: int = 5
## IncursionState.report key: the raid's wormhole is open, so the Shutter is jammed.
const JAMMED: String = "ring_open"


## True when nothing holds the Ring: no wormhole, no dial, no call, no raid standing in it.
static func is_ring_free(state: GameState) -> bool:
	var gate: GateState = state.gate
	return gate.mode == GateState.RingMode.IDLE and not gate.has_incoming() and not is_jammed(state)


## True while a raid holds the Ring open: the Shutter cannot close.
static func is_jammed(state: GameState) -> bool:
	return state.incursion.is_active() and state.incursion.report.get(JAMMED, false) == true


## Rings the Ring for [param caller] with [param what] (a conversation, TeamReturn.CALL, an
## IncursionDef id or a stranger's visit), and settles it at once unless calls are staged.
static func ring(state: GameState, caller: StringName, what: StringName) -> void:
	var gate: GateState = state.gate
	gate.incoming_faction = caller
	gate.incoming_conversation = what
	gate.incoming_until_tick = state.clock.tick + STAGED_TICKS
	if not gate.staged_calls:
		resolve(state)
		return
	state.events.post(&"incoming_wormhole", [caller])
	state.events.post(&"notice_posted", [GateSystem.INCOMING_NOTICE])


## True when the waiting call is one of ours: a team coming home or calling for help.
static func is_ours(state: GameState) -> bool:
	return state.gate.has_incoming() and _is_team(state)


## The team that is ringing, or null.
static func team(state: GameState) -> ExpeditionState:
	return state.expeditions.caller() if is_ours(state) else null


## The world the waiting call comes from; &"" when there is none.
static func origin(state: GameState) -> StringName:
	var gate: GateState = state.gate
	if not gate.has_incoming():
		return &""
	if _is_team(state):
		var plan: ExpeditionState = state.expeditions.caller()
		return &"" if plan == null else plan.world_id
	if StrangerRules.is_stranger(gate.incoming_faction):
		return StrangerRules.world_of(gate.incoming_conversation)
	return IncomingRules.world_of(state, gate.incoming_faction, gate.incoming_conversation)


## The eighth seal locks: the caller is let through or shut out by where the Shutter stands.
static func resolve(state: GameState) -> void:
	if not state.gate.has_incoming():
		return
	var world: StringName = origin(state)
	var caller: StringName = state.gate.incoming_faction
	var opened: bool = not ShutterRules.is_closed(state)
	state.events.post(ENDED_EVENT, [opened, caller, world])
	if _is_team(state):
		_resolve_team(state, opened)
	elif StrangerRules.is_stranger(caller):
		StrangerRules.resolve(state, opened)
	elif is_raid(state):
		_resolve_raid(state)
	elif opened:
		IncomingRules.answer(state)
	else:
		state.gate.clear_incoming()


## True when the waiting call is a raid.
static func is_raid(state: GameState) -> bool:
	return state.incursion_defs.has(state.gate.incoming_conversation)


static func _is_team(state: GameState) -> bool:
	return state.gate.incoming_faction == TeamContactRules.TEAM_CALLER


static func _resolve_team(state: GameState, opened: bool) -> void:
	var plan: ExpeditionState = state.expeditions.caller()
	if plan == null:
		state.gate.clear_incoming()
	elif not opened and state.gate.incoming_conversation == FieldTrouble.RING_CONVERSATION:
		TeamContactRules.ignore_call(state)
	elif not opened:
		TeamReturn.shut_out(state, plan)
	elif state.gate.incoming_conversation == TeamReturn.CALL:
		TeamReturn.come_through(state, plan)
	else:
		IncomingRules.answer(state)


## A raid the closed Shutter stops ends here; any other comes on, its wormhole open unless
## the Shutter is closed.
static func _resolve_raid(state: GameState) -> void:
	var def: IncursionDef = state.incursion_defs[state.gate.incoming_conversation]
	state.gate.clear_incoming()
	if not IncursionRules.start(state, def.id).is_ok:
		return
	if ShutterRules.stops_wave(state, def):
		state.incursion.report["shutter"] = true
		IntruderRules.finish(state)
	elif not ShutterRules.is_closed(state):
		state.incursion.report[JAMMED] = true
