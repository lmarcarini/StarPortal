class_name InstabilityRules
extends RefCounted
## How unstable the open wormhole is, from 0 (just opened) to [constant LIMIT] (it collapses): the
## share of its open time that has passed plus the strain of everything sent through it
## (GateState.strain). A Drone flight strains it once, after the Drone is back or lost, so the
## collapse never strands it; a team strains it by each member, once all are through. The strain of
## a passage is a seeded roll (BalanceConfig, Instability), so nobody can count passages exactly.
## The Control Room's analysts soften each roll (GateState.steadiness, ControlRoomRules).
## With nothing sent through, only the maximum open time closes the wormhole, as before. An answered
## incoming wormhole is held by the far side and takes no strain.
## [br][br]
## A passage is a command, so it can bring the wormhole down while the clock is held (the portal
## view): the view shows the passage, then submits CollapseWormholeCommand. While the clock runs
## GateSystem closes it on the next tick.
## Bible: docs/bible/game-design.md#time-real-time-with-pause

## What the instability gauge can tell (S19): four bands. The Precise scale (S21) adds the number.
enum Band { CALM, RESTLESS, VIOLENT, CRITICAL }

## The instability at which the wormhole collapses.
const LIMIT: int = 100
## Id of the random stream passages roll on.
const STREAM: StringName = &"instability"
## Close reason of a collapse (wormhole_closed).
const REASON: StringName = &"unstable"
## Refusal of anything sent through a wormhole that is collapsing.
const COLLAPSING: StringName = &"collapsing"
## The least instability of each band above CALM.
const BAND_FROM: Array[int] = [35, 65, 85]


## The instability of the open wormhole of [param state] at the clock's tick: 0 to LIMIT, 0 with
## none open.
static func level(state: GameState) -> int:
	return level_at(state, state.clock.tick)


## The instability of the open wormhole of [param state] at [param tick].
static func level_at(state: GameState, tick: int) -> int:
	var gate: GateState = state.gate
	if gate.mode != GateState.RingMode.LOCKED or state.balance == null:
		return 0
	var open_for: int = maxi(tick - gate.lock_started_tick, 0)
	var aged: int = open_for * LIMIT / GateQueries.max_open_ticks(state)
	return clampi(aged + gate.strain, 0, LIMIT)


## True when strain has brought the open wormhole of [param state] to its limit: it is collapsing.
static func is_collapsing(state: GameState) -> bool:
	return is_collapsing_at(state, state.clock.tick)


## is_collapsing() at [param tick]. Without strain the open time alone closes it (GateSystem).
static func is_collapsing_at(state: GameState, tick: int) -> bool:
	return state.gate.strain > 0 and level_at(state, tick) >= LIMIT


## The band the gauge shows for the open wormhole of [param state].
static func band(state: GameState) -> Band:
	return band_of(level(state))


## The band of instability [param value].
static func band_of(value: int) -> Band:
	var found: int = Band.CALM
	for from: int in BAND_FROM:
		if value >= from:
			found += 1
	return found as Band


## Strains the open wormhole of [param state] with one Drone flight. Call only from
## Command.apply(), after the flight.
static func strain_by_drone(state: GameState) -> void:
	_strain(state, state.balance.drone_strain, 1)


## Strains the open wormhole of [param state] with a team of [param members]. Call only from
## Command.apply() or SimSystem.tick(), once the team is through.
static func strain_by_team(state: GameState, members: int) -> void:
	_strain(state, state.balance.member_strain, members)


static func _strain(state: GameState, span: Vector2i, times: int) -> void:
	if state.gate.mode != GateState.RingMode.LOCKED or state.gate.is_incoming_lock():
		return
	var rng: RandomNumberGenerator = state.random.stream(STREAM)
	for passage: int in times:
		var rolled: int = rng.randi_range(span.x, span.y)
		state.gate.strain += roundi(rolled * 100.0 / (100 + state.gate.steadiness))
	state.gate.strain = mini(state.gate.strain, LIMIT)
