class_name RingLook
extends RefCounted
## What the Ring should look like now, read from the Gate's state: pure, no animation. The
## Gate station's ring layers animate towards it.
## Bible: docs/content/interface-rethink.md sections 4 (Gate) and 7

## IDLE dark; DIALING seals locking (all of them: about to open); OPEN a wormhole (own
## or answered incoming); INCOMING a wormhole from the far side waiting for an answer.
enum Phase { IDLE, DIALING, OPEN, INCOMING }

## Seal lamps on the Ring.
const SEALS: int = 8

## Values of call_seals: no call plays, or its horizon has burst out.
const NO_CALL: int = -1
const CALL_OPEN: int = SEALS + 1

## Seals of an incoming call locked so far while the portal view plays it (IncomingWatch); the
## Ring, its sounds and the address screen follow it. NO_CALL while none plays.
static var call_seals: int = NO_CALL

## The phase.
var phase: Phase = Phase.IDLE
## Seal lamps lit, 0 to SEALS.
var seals: int = 0
## The open wormhole is hostile (tints the horizon to the alarm state).
var hostile: bool = false
## The Shutter is closed over the hole.
var shutter_closed: bool = false


## The look of [param gate] at clock [param tick], a dial taking [param dial_ticks] ticks.
static func of(gate: GateState, tick: int, dial_ticks: int) -> RingLook:
	var look: RingLook = RingLook.new()
	look.shutter_closed = gate.shutter == GateState.Shutter.CLOSED
	match gate.mode:
		GateState.RingMode.DIALING:
			look.phase = Phase.DIALING
			look.seals = seals_at(tick - gate.dial_started_tick, dial_ticks)
		GateState.RingMode.LOCKED:
			look.phase = Phase.OPEN
			look.seals = SEALS
			look.hostile = gate.is_hostile
		_:
			if gate.has_incoming():
				look.phase = Phase.INCOMING
				look.seals = SEALS
	return look


## The look of [param state]'s Ring. While the lock sequence is still on the screen (its clock
## hold, GateDialFlow.HOLD) a Ring that has locked shows all its seals but is not open yet: the
## horizon opens, for the eye and the ear, once the player can see it.
static func of_state(state: GameState) -> RingLook:
	var ticks: int = state.balance.dial_duration_ticks if state.balance != null else 1
	var look: RingLook = of(state.gate, state.clock.tick, ticks)
	if look.phase == Phase.INCOMING and call_seals != NO_CALL:
		look.phase = Phase.OPEN if call_seals == CALL_OPEN else Phase.DIALING
		look.seals = mini(call_seals, SEALS)
	if look.phase == Phase.IDLE and IncomingCalls.is_jammed(state):
		look.phase = Phase.OPEN
		look.seals = SEALS
		look.hostile = true
	if look.phase == Phase.OPEN and state.clock.holds.has(GateDialFlow.HOLD):
		look.phase = Phase.DIALING
	return look


## Seals locked after [param elapsed] of [param total] dialling ticks: the eighth (CAIRN's
## mark) locks as the dial resolves, so a dial still running shows at most seven.
static func seals_at(elapsed: int, total: int) -> int:
	if total <= 0:
		return SEALS - 1
	var share: float = clampf(float(elapsed + 1) / float(total), 0.0, 1.0)
	return mini(SEALS - 1, floori(share * (SEALS - 1) + 0.0001))
