class_name StrangerRules
extends RefCounted
## Strangers at the Ring (owner, 2026-12-30): from Act 2, when word of the base has spread, an
## unknown caller dials it now and then. Most often nobody comes through; sometimes something is
## thrown in (a specimen of the world it comes from); once in a while it is a thief. In Act 3 they
## call more often and more of them are hostile. They always dial from a world the base knows, so
## a traced address alone does not say that it is a team of ours. A thief only comes to a base
## with a Shutter to close, or in Act 3. Mutates: call only from Command.apply() or a system.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Incoming calls)

## GateState.incoming_faction of a stranger.
const CALLER: StringName = &"stranger"
## The random stream.
const STREAM: StringName = &"strangers"
## Flag (true) that starts Act 3 (Act1Rules.COMPLETE_FLAG starts Act 2). The act itself is not
## built yet: whatever begins it sets this.
const ACT3_FLAG: StringName = &"act3_started"
## What a stranger does with an open Ring: nothing, throw something in, or come to steal.
const EMPTY: StringName = &"empty"
const THROWN: StringName = &"thrown"
const THIEF: StringName = &"thief"
## The thief's IncursionDef.
const THIEF_DEF: StringName = &"incursion_stranger_thief"
## The chance a day of a call, and the least days between two, in Act 2 and in Act 3.
const DAILY_CHANCE: Array[float] = [0.08, 0.16]
const GAP_DAYS: Array[int] = [8, 4]
## Weights of EMPTY, THROWN and THIEF in Act 2 and in Act 3.
const WEIGHTS: Array[Array] = [[5, 3, 2], [2, 2, 6]]
## Event posted when a stranger's wormhole opens: (what, world id).
const EVENT: StringName = &"stranger_called"


## True when [param caller] (GateState.incoming_faction) is a stranger.
static func is_stranger(caller: StringName) -> bool:
	return caller == CALLER


## The world of a stranger's [param visit] ("what:world id").
static func world_of(visit: StringName) -> StringName:
	return StringName(String(visit).get_slice(":", 1))


## 0 in Act 2, 1 in Act 3, -1 before.
static func act_index(state: GameState) -> int:
	if not Act1Rules.is_complete(state):
		return -1
	return 1 if state.flags.get(ACT3_FLAG, false) == true else 0


## The daily roll: rings the Ring when a stranger calls. A busy Ring gets no call.
static func on_day(state: GameState) -> void:
	var act: int = act_index(state)
	if act < 0 or not IncomingCalls.is_ring_free(state) or state.incursion.is_active():
		return
	var day: int = TimeMath.day_index(state.clock.tick)
	var last: int = state.incursion.last_day.get(CALLER, -GAP_DAYS[0])
	var rng: RandomNumberGenerator = state.random.stream(STREAM)
	if day - last < GAP_DAYS[act] or rng.randf() >= DAILY_CHANCE[act]:
		return
	var worlds: Array[StringName] = callers(state)
	if worlds.is_empty():
		return
	state.incursion.last_day[CALLER] = day
	var world: StringName = worlds[rng.randi_range(0, worlds.size() - 1)]
	var what: StringName = _pick(state, world, rng)
	IncomingCalls.ring(state, CALLER, StringName("%s:%s" % [what, world]))


## The worlds a stranger may dial from: those in the Address Book with nobody of ours on them.
static func callers(state: GameState) -> Array[StringName]:
	var found: Array[StringName] = []
	for entry: AddressEntry in state.address_book.entries:
		var world: StringName = entry.world_id
		if world.is_empty() or world in found or state.expeditions.is_out_at(world):
			continue
		found.append(world)
	IdOrder.sort(found)
	return found


## The eighth seal locks on a stranger: with [param opened] the Ring opens and it does what it
## came for; a closed Shutter keeps it, and what it was, out.
static func resolve(state: GameState, opened: bool) -> void:
	var visit: StringName = state.gate.incoming_conversation
	var world: StringName = world_of(visit)
	var what: StringName = StringName(String(visit).get_slice(":", 0))
	if not opened:
		state.gate.clear_incoming()
		return
	state.events.post(EVENT, [what, world])
	if what == THIEF:
		state.gate.clear_incoming()
		if IncursionRules.start(state, THIEF_DEF).is_ok:
			state.incursion.report[IncomingCalls.JAMMED] = true
		return
	RingControl.answer_incoming(state.gate, world, state.clock.tick)
	if what == THROWN:
		SpecimenRules.add(state, world)


## True when a stranger's open wormhole has been open long enough and should close.
static func is_done(state: GameState) -> bool:
	var gate: GateState = state.gate
	return (
		gate.is_incoming_lock()
		and is_stranger(gate.incoming_faction)
		and state.clock.tick - gate.lock_started_tick >= TeamContactRules.RETURN_TICKS
	)


static func _pick(state: GameState, world: StringName, rng: RandomNumberGenerator) -> StringName:
	var act: int = act_index(state)
	var weights: Array = WEIGHTS[act].duplicate()
	if SpecimenRules.kind_of(state, world).is_empty():
		weights[1] = 0
	var guarded: bool = ShutterRules.is_installed(state) or act == 1
	if not guarded or not state.incursion_defs.has(THIEF_DEF):
		weights[2] = 0
	var total: int = weights[0] + weights[1] + weights[2]
	var roll: int = rng.randi_range(1, total)
	if roll <= weights[0]:
		return EMPTY
	return THROWN if roll <= weights[0] + weights[1] else THIEF
