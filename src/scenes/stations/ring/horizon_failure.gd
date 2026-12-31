class_name HorizonFailure
extends RefCounted
## How the Ring looks while a dial fails (owner, 2026-12-31): one short show for each reason, for
## both pictures of the horizon (Ring3D, HorizonLayer). [RingLayer] owns one and moves it on;
## [HorizonMotion] hands what it says to the shader.
## NO_ANSWER (a wrong address): seven seals hold and the eighth keeps slipping; the water creeps in
## from the rim, never meets in the middle and slides back. NO_CHARGE: the water comes, dim, browns
## out in stutters and drains. NO_CAPACITY: it comes too fast and too bright, lightning runs over
## it and the breakers cut it off at once. BLOCKED: the wormhole opens but the water strikes
## something solid behind it three times, sets grey, and drains.
## With reduced motion the water only comes and goes, in the colour of its reason.
## Bible: docs/content/interface-reference.md section 7

## Why the dial fails.
enum Kind { NONE, NO_ANSWER, NO_CHARGE, NO_CAPACITY, BLOCKED }

## Seconds each show takes, by Kind.
const SECONDS: Array[float] = [0.0, 3.8, 3.8, 3.0, 4.4]
## The sound of each, by Kind (tools/audio/gen_gate.py keeps the same times as here).
const SOUNDS: Array[StringName] = [
	&"", &"gate_fail_no_answer", &"gate_fail_no_charge", &"gate_fail_overload", &"gate_fail_blocked"
]
## What the portal view says of each, by Kind (translation keys).
const LINES: Array[String] = [
	"", "PORTAL_FAIL_ADDRESS", "PORTAL_FAIL_CHARGE", "PORTAL_FAIL_CAPACITY", "PORTAL_FAIL_BLOCKED"
]
## Why, on the hover card of the key that dialled, by Kind (translation keys).
const REASONS: Array[String] = [
	"PORTAL_DIAL_FELL_THROUGH",
	"PORTAL_DIAL_FELL_THROUGH",
	"GATE_DIAL_REJECT_CHARGE",
	"GATE_DIAL_REJECT_CAPACITY",
	"PORTAL_DIAL_BLOCKED",
]

## NO_ANSWER: how far in the water gets, and when it lets go.
const CREEP: float = 0.46
const LET_GO_AT: float = 2.5
## NO_ANSWER: seconds between two tries of the eighth seal, and the share of them it holds.
const TRY_SECONDS: float = 0.8
const TRY_HOLDS: float = 0.4
## NO_CHARGE: the water drains from here.
const BROWN_OUT_AT: float = 2.4
## NO_CAPACITY: the breakers trip.
const TRIP_AT: float = 2.0
const TRIP_SECONDS: float = 0.14
## BLOCKED: when the water strikes the far side, how hard, and when it drains.
const KNOCKS: Array[float] = [1.2, 1.85, 2.5]
const KNOCK_STRENGTH: float = 2.6
const KNOCK_SECONDS: float = 0.5
## BLOCKED: how far a blow buckles the water inward (further and it would reach the hall's wall).
const BUCKLE: float = 0.16
const GIVE_UP_AT: float = 3.2

## Reduced motion: seconds the water takes to come and to go.
const FADE_SECONDS: float = 0.8

## The reason shown now; NONE when no dial is failing.
var kind: Kind = Kind.NONE
## Seconds since the show began.
var age: float = 0.0


## The reason a dial that resolved as [param outcome] failed; NONE for a lock.
static func of_outcome(outcome: DialOutcome.Kind) -> Kind:
	if DialOutcome.is_lock(outcome):
		return Kind.NONE
	return Kind.BLOCKED if outcome == DialOutcome.Kind.BLOCKED else Kind.NO_ANSWER


## The reason behind the dial refusal [param code] (DialCommand); NONE for one that is not about
## the Ring's power (those never start to dial).
static func of_refusal(code: StringName) -> Kind:
	match code:
		&"insufficient_charge":
			return Kind.NO_CHARGE
		&"insufficient_capacity":
			return Kind.NO_CAPACITY
	return Kind.NONE


## Starts the show of [param reason].
func start(reason: Kind) -> void:
	kind = reason
	age = 0.0


## Ends it at once.
func stop() -> void:
	kind = Kind.NONE
	age = 0.0


## True while a dial is failing.
func is_playing() -> bool:
	return kind != Kind.NONE


## Moves on by [param delta] seconds; true when the show has just ended.
func advance(delta: float) -> bool:
	if not is_playing():
		return false
	age += delta
	if age < SECONDS[kind]:
		return false
	stop()
	return true


## How much of the hole the water covers, 0 to 1.
func amount() -> float:
	if not _moves():
		var most: float = CREEP if kind == Kind.NO_ANSWER else 1.0
		var going: float = (SECONDS[kind] - age) / FADE_SECONDS
		return most * clampf(minf(age / FADE_SECONDS, going), 0.0, 1.0)
	match kind:
		Kind.NO_ANSWER:
			var reach: float = CREEP * smoothstep(0.0, 1.4, age) + 0.05 * sin(age * 6.0) * _early()
			return maxf(0.0, reach * (1.0 - smoothstep(LET_GO_AT, SECONDS[kind] - 0.3, age)))
		Kind.NO_CHARGE:
			return smoothstep(0.0, 1.1, age) * (1.0 - smoothstep(BROWN_OUT_AT, 3.6, age))
		Kind.NO_CAPACITY:
			return (
				smoothstep(0.0, 0.6, age) * (1.0 - smoothstep(TRIP_AT, TRIP_AT + TRIP_SECONDS, age))
			)
		Kind.BLOCKED:
			return smoothstep(0.0, 1.0, age) * (1.0 - smoothstep(GIVE_UP_AT, 4.2, age))
	return 0.0


## True while the water leaves by draining into the centre (else it goes back to the rim).
func is_closing() -> bool:
	if not _moves():
		return false
	return (
		(kind == Kind.NO_CHARGE and age > BROWN_OUT_AT)
		or (kind == Kind.BLOCKED and age > GIVE_UP_AT)
	)


## The column (HorizonMotion.surge()): above 0 out of the Ring, below 0 sucked in behind it.
func surge() -> float:
	if not _moves():
		return 0.0
	if kind == Kind.NO_CAPACITY:
		return 0.55 * smoothstep(1.3, TRIP_AT, age) * _before_trip()
	if kind == Kind.BLOCKED:
		return -BUCKLE * knock()
	return 0.0


## How rough the water is.
func chop() -> float:
	if not _moves():
		return 0.0
	match kind:
		Kind.NO_ANSWER:
			return 1.0
		Kind.NO_CHARGE:
			return 0.3
		Kind.NO_CAPACITY:
			return 0.6 + 2.0 * smoothstep(0.3, TRIP_AT, age)
	return 0.8 * (1.0 - set_hard())


## How bright the water and its light are: 1 as in an open Ring.
func power() -> float:
	match kind:
		Kind.NO_ANSWER:
			return 0.8
		Kind.NO_CHARGE:
			return _brown_out() if _moves() else 0.4
		Kind.NO_CAPACITY:
			return 1.0 + 1.3 * smoothstep(0.4, TRIP_AT, age) if _moves() else 1.4
	return 1.0


## How much lightning runs over the water, 0 to 1.
func arcs() -> float:
	if kind != Kind.NO_CAPACITY or not _moves():
		return 0.0
	return smoothstep(0.35, 1.3, age) * _before_trip()


## How far the water has set against what blocks the far side, 0 to 1.
func set_hard() -> float:
	if kind != Kind.BLOCKED:
		return 0.0
	return smoothstep(KNOCKS[0], KNOCKS[2], age) if _moves() else 1.0


## The last blow on the far side: 1 as it lands, 0 once it has died away.
func knock() -> float:
	if kind != Kind.BLOCKED or not _moves():
		return 0.0
	var now: float = 0.0
	for at: float in KNOCKS:
		if age >= at:
			now = pow(1.0 - clampf((age - at) / KNOCK_SECONDS, 0.0, 1.0), 2.0)
	return now


## True when a blow landed in the last [param delta] seconds (its ripple starts).
func struck(delta: float) -> bool:
	if kind != Kind.BLOCKED:
		return false
	return KNOCKS.any(func(at: float) -> bool: return age >= at and age - delta < at)


## Seal lamps lit, 0 to RingLook.SEALS.
func seals() -> int:
	var all: int = RingLook.SEALS
	match kind:
		Kind.NO_ANSWER:
			if age > LET_GO_AT:
				var gone: float = (age - LET_GO_AT) / (SECONDS[kind] - LET_GO_AT)
				return maxi(0, all - 1 - floori(gone * all))
			var holds: bool = _moves() and fmod(age, TRY_SECONDS) < TRY_SECONDS * TRY_HOLDS
			return all if holds else all - 1
		Kind.NO_CHARGE:
			return all if power() > 0.24 and age < BROWN_OUT_AT + 0.6 else 0
		Kind.NO_CAPACITY:
			return all if age < TRIP_AT else 0
		Kind.BLOCKED:
			return all if age < GIVE_UP_AT else 0
	return 0


## The light of a dial without the charge for it: weak, falling in stutters.
func _brown_out() -> float:
	var falls: float = lerpf(0.7, 0.26, smoothstep(0.9, 3.4, age))
	var stutter: float = sin(age * 23.0) * sin(age * 9.7) + 0.6 * sin(age * 41.0)
	return falls * (1.0 - 0.5 * smoothstep(0.35, 0.6, stutter) * smoothstep(0.7, 1.2, age))


func _before_trip() -> float:
	return 1.0 if age < TRIP_AT else 0.0


func _early() -> float:
	return smoothstep(0.8, 1.4, age)


func _moves() -> bool:
	return Settings.get_bool(&"display", &"ambient_movement")
