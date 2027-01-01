class_name FaceActing
extends RefCounted
## What a live portrait's face does from one moment to the next: the expression of the mood it is
## given, a mouth that follows the voice heard, blinks, looks, small turns of the head and breath.
## Plain numbers, moved on by [method advance]: [LivePortrait] puts them on the figure. Its chances
## come from a stream of its own.
## Bible: docs/content/portraits.md ("Moving faces")

## How far each move of [FaceMoves] goes for each mood; and the head's "nod" (down), "turn" and
## "tilt" in degrees.
const MOODS: Dictionary[StringName, Dictionary] = {
	&"neutral": {},
	&"pleased": {&"smile": 0.85, &"raise": 0.25, &"blink": 0.10, &"nod": -1.5, &"tilt": 1.5},
	&"wary": {&"knit": 0.60, &"frown": 0.30, &"blink": 0.22, &"nod": 2.0, &"turn": 4.0},
	&"angry":
	{&"knit": 1.15, &"raise": -0.25, &"frown": 0.60, &"blink": 0.14, &"wide": 0.25, &"nod": 4.0},
	&"worried": {&"grieve": 0.80, &"raise": 0.25, &"frown": 0.50, &"blink": -0.06, &"tilt": -2.0},
	&"sad": {&"grieve": 1.05, &"frown": 0.85, &"blink": 0.34, &"nod": 6.0, &"tilt": -2.5},
	&"surprised": {&"raise": 1.20, &"blink": -0.22, &"jaw": 0.14, &"wide": -0.20, &"nod": -2.5},
	&"pained":
	{&"grieve": 0.55, &"knit": 0.55, &"frown": 0.45, &"blink": 0.38, &"wide": 0.45, &"nod": 4.0},
}
## Shares a second at which an expression comes, and the mouth opens and shuts.
const EASE: float = 4.5
const MOUTH_OPENS: float = 38.0
const MOUTH_SHUTS: float = 22.0
## Seconds between two blinks, and of one.
const BLINK_EVERY := Vector2(1.8, 5.2)
const BLINK_SECONDS: float = 0.17
## How often a second blink follows at once.
const BLINK_TWICE: float = 0.15
## Seconds a look lasts, how often it strays from the camera, and how far, in radii of the iris.
const LOOK_EVERY := Vector2(0.9, 3.2)
const LOOK_STRAYS: float = 0.45
const LOOK_FAR := Vector2(0.34, 0.14)
## Degrees the head turns by itself: down, to the side and over, and while speaking.
const SWAY := Vector3(1.0, 1.8, 0.9)
const SPEAKING_SWAY := Vector3(2.2, 3.4, 1.4)
const BREATH_SECONDS: float = 4.2

## The mood shown, one of [constant MOODS]; any other is neutral.
var mood: StringName = &"neutral"
## Off for a face that only speaks and changes its expression (reduced motion).
var is_lively: bool = true
## How far each move goes, by name.
var moves: Dictionary[StringName, float] = {}
## Where the eyes look from straight ahead, in radii of the iris: right and down in the picture.
var look := Vector2.ZERO
## The head's turn in degrees: down, to the picture's right, and over.
var head := Vector3.ZERO
## The breath, from -1 to 1.
var breath: float = 0.0

var _rng := RandomNumberGenerator.new()
var _feeling: Dictionary[StringName, float] = {}
var _mouth := Vector2.ZERO
## How much was said in the last second or so.
var _stress: float = 0.0
var _time: float = 0.0
var _blink_in: float = 1.0
var _blinks_for: float = 0.0
var _look_in: float = 0.5
var _look_to := Vector2.ZERO


## A face that moves like nobody else's with another [param own_seed].
static func of(own_seed: int) -> FaceActing:
	var acting := FaceActing.new()
	acting._rng.seed = own_seed
	acting._time = acting._rng.randf() * 60.0
	acting._blink_in = acting._rng.randf_range(0.4, BLINK_EVERY.y)
	acting._add_up()
	return acting


## Moves on by [param delta] seconds while [param voice] is heard: how open the mouth is (0 to 1)
## and how wide (1) or round (-1).
func advance(delta: float, voice: Vector2) -> void:
	_time += delta
	_feel(delta)
	var gain: float = MOUTH_OPENS if voice.x > _mouth.x else MOUTH_SHUTS
	_mouth = _mouth.lerp(voice, 1.0 - exp(-gain * delta))
	_stress = lerpf(_stress, voice.x, 1.0 - exp(-3.0 * delta))
	if is_lively:
		_blink(delta)
		_glance(delta)
		_sway()
	else:
		_blinks_for = 0.0
		look = Vector2.ZERO
		breath = 0.0
		head = _posture()
	_add_up()


## Shows [member mood] at once.
func settle() -> void:
	_feeling.clear()
	var wanted: Dictionary = MOODS.get(mood, {})
	for part: StringName in wanted:
		_feeling[part] = wanted[part]
	_add_up()


## True in the middle of a blink.
func is_blinking() -> bool:
	return _blinks_for > 0.0


func _feel(delta: float) -> void:
	var wanted: Dictionary = MOODS.get(mood, {})
	var share: float = 1.0 - exp(-EASE * delta)
	for part: StringName in wanted:
		if not _feeling.has(part):
			_feeling[part] = 0.0
	for part: StringName in _feeling:
		var to: float = wanted.get(part, 0.0)
		_feeling[part] = lerpf(_feeling[part], to, share)


func _blink(delta: float) -> void:
	_blinks_for = maxf(0.0, _blinks_for - delta)
	_blink_in -= delta
	if _blink_in > 0.0:
		return
	_blinks_for = BLINK_SECONDS
	_blink_in = _rng.randf_range(BLINK_EVERY.x, BLINK_EVERY.y)
	if _rng.randf() < BLINK_TWICE:
		_blink_in = BLINK_SECONDS * 1.6


func _glance(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = _rng.randf_range(LOOK_EVERY.x, LOOK_EVERY.y)
		_look_to = Vector2.ZERO
		if _rng.randf() < LOOK_STRAYS:
			_look_to = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * LOOK_FAR
	look = look.lerp(_look_to, 1.0 - exp(-28.0 * delta))


func _sway() -> void:
	breath = sin(_time * TAU / BREATH_SECONDS)
	var slow := Vector3(
		sin(_time * 0.61) + 0.5 * sin(_time * 1.27 + 1.0),
		sin(_time * 0.43 + 2.0) + 0.5 * sin(_time * 0.97),
		sin(_time * 0.37 + 4.0) + 0.5 * sin(_time * 0.83 + 2.0)
	)
	var quick := Vector3(
		sin(_time * 4.1) + 0.6 * sin(_time * 6.7 + 1.0),
		sin(_time * 1.9 + 1.0) + 0.5 * sin(_time * 3.3),
		sin(_time * 2.3 + 3.0)
	)
	var speaks: float = minf(1.0, _stress * 2.0)
	head = _posture() + slow * SWAY * 0.67 + quick * SPEAKING_SWAY * 0.6 * speaks
	# The eyes stay on whoever they look at while the head turns.
	head.x += _mouth.x * 1.2
	head.y += look.x * 4.0


## The head's place in the mood shown.
func _posture() -> Vector3:
	return Vector3(_felt(&"nod"), _felt(&"turn"), _felt(&"tilt"))


func _felt(part: StringName) -> float:
	return _feeling.get(part, 0.0)


func _add_up() -> void:
	for move: StringName in FaceMoves.NAMES:
		moves[move] = _felt(move)
	# An open mouth smiles and frowns less.
	var open: float = clampf(_mouth.x, 0.0, 1.0)
	moves[&"smile"] *= 1.0 - 0.35 * open
	moves[&"frown"] *= 1.0 - 0.45 * open
	moves[&"jaw"] += open * 0.80
	moves[&"wide"] += _mouth.y * minf(1.0, open * 2.5)
	moves[&"raise"] += clampf(_stress - 0.30, 0.0, 0.4) * 0.9
	if is_blinking():
		var through: float = 1.0 - _blinks_for / BLINK_SECONDS
		# Down faster than up.
		var shut: float = through / 0.35 if through < 0.35 else 1.0 - (through - 0.5) / 0.5
		moves[&"blink"] = lerpf(moves[&"blink"], 1.0, clampf(shut, 0.0, 1.0))
