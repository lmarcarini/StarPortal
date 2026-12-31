class_name HorizonMotion
extends RefCounted
## How the event horizon moves, for both of its pictures (Ring3D, HorizonLayer): from how far it
## is open it works out the opening (the water comes in from the rim while the opening sound
## swells, then its bang throws a column of water out, which falls back past the surface and
## leaves it rippling), the closing (the water drains into the centre) and the ripples of what
## goes through, and hands them to the shader. With reduced motion there is no column, no drain
## and no ripple: the water only comes and goes.
## Bible: docs/content/interface-reference.md section 7

## Seconds from the horizon starting to open to the column (the bang of the sound gate_open), and
## how long the column takes to rise, fall back and come to rest.
const SURGE_AT: float = 1.35
const SURGE_SECONDS: float = 1.3
## Shares of that time: the column at its highest, and at its deepest behind the Ring.
const PEAK: float = 0.25
const DIP: float = 0.7
## How far it falls back behind the Ring, as a share of the column.
const DIP_DEPTH: float = 0.18
## How hard the falling column hits the water (a person is 1).
const FALL_STRENGTH: float = 3.0
## How rough the water is at most while it opens and while it drains, and how fast it calms.
const ROUGH_OPENING: float = 1.2
const ROUGH_CLOSING: float = 1.6
const CALMING: float = 0.9
## Seconds after which the opening is over.
const OPENING_OVER: float = 7.0

## The ripples running.
var ripples: HorizonRipples = HorizonRipples.new()

## Seconds since the horizon began to open; negative when no opening plays.
var _age: float = -1.0
var _open: float = 0.0
var _closing: bool = false
var _failure: HorizonFailure = null


## Moves on by [param delta] seconds, the horizon now [param open] (0 to 1). While [param failure]
## plays (a dial failing) it says how the water moves instead.
func advance(delta: float, open: float, failure: HorizonFailure = null) -> void:
	_failure = failure if failure != null and failure.is_playing() else null
	if _failure != null:
		_follow_failure(delta, open)
		return
	var moves: bool = Settings.get_bool(&"display", &"ambient_movement")
	var before: float = _age
	if _open <= 0.0 and open > 0.0:
		_age = 0.0 if moves else -1.0
	elif _age >= 0.0:
		_age += delta
	if open < _open:
		_closing = moves
		_age = -1.0
	elif open > _open:
		_closing = false
	if _age >= OPENING_OVER:
		_age = -1.0
	_open = open
	ripples.advance(delta)
	if open <= 0.0:
		ripples.clear()
	var fall: float = SURGE_AT + SURGE_SECONDS * DIP
	if before < fall and _age >= fall:
		ripples.add(Vector2.ZERO, FALL_STRENGTH)


## The column now: 1 at its highest, below 0 behind the Ring, 0 at rest.
func surge() -> float:
	if _failure != null:
		return _failure.surge()
	return surge_at(_age)


## True while the water drains into the centre.
func is_closing() -> bool:
	return _closing


## Sends everything to [param material], a horizon shader; [param time] is the seconds of
## shimmer.
func send_to(material: ShaderMaterial, time: float, hostile: bool) -> void:
	material.set_shader_parameter(&"amount", _open)
	material.set_shader_parameter(&"closing", 1.0 if _closing else 0.0)
	material.set_shader_parameter(&"surge", surge())
	material.set_shader_parameter(&"chop", _chop())
	var fails: bool = _failure != null
	material.set_shader_parameter(&"power", _failure.power() if fails else 1.0)
	material.set_shader_parameter(&"arcs", _failure.arcs() if fails else 0.0)
	material.set_shader_parameter(&"solid", _failure.set_hard() if fails else 0.0)
	material.set_shader_parameter(&"knock", _failure.knock() if fails else 0.0)
	material.set_shader_parameter(&"ripples", ripples.packed())
	material.set_shader_parameter(&"ripple_seconds", HorizonRipples.SECONDS)
	material.set_shader_parameter(&"time", time)
	material.set_shader_parameter(&"hostile", 1.0 if hostile else 0.0)


func _follow_failure(delta: float, open: float) -> void:
	_open = open
	_age = -1.0
	_closing = _failure.is_closing()
	ripples.advance(delta)
	if _failure.struck(delta):
		ripples.add(Vector2.ZERO, HorizonFailure.KNOCK_STRENGTH)


func _chop() -> float:
	if _failure != null:
		return _failure.chop()
	return ROUGH_CLOSING * (1.0 - _open) if _closing else chop_at(_age)


## The column [param age] seconds after the horizon began to open.
static func surge_at(age: float) -> float:
	var share: float = (age - SURGE_AT) / SURGE_SECONDS
	if share <= 0.0 or share >= 1.0:
		return 0.0
	if share < PEAK:
		return sin(share / PEAK * PI * 0.5)
	if share < DIP:
		return lerpf(1.0, -DIP_DEPTH, smoothstep(PEAK, DIP, share))
	return -DIP_DEPTH * (1.0 - smoothstep(DIP, 1.0, share))


## How rough the water is [param age] seconds after the horizon began to open: rising to the
## surge, calming after it; 0 when no opening plays.
static func chop_at(age: float) -> float:
	if age < 0.0:
		return 0.0
	var after: float = maxf(0.0, age - SURGE_AT - SURGE_SECONDS * DIP)
	return ROUGH_OPENING * smoothstep(0.0, SURGE_AT, age) * exp(-after * CALMING)
