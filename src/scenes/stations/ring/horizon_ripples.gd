class_name HorizonRipples
extends RefCounted
## The ripples on the event horizon where something goes through (owner 2026-12-21): people of a
## team, the Drone, and the column of the opening falling back. Each starts at the point touched
## and runs out over the surface as a train of waves. Points are in the horizon's own space (the
## centre is 0, the rim is 1). Feeds the `ripples` uniform of both horizon shaders through
## [HorizonMotion]. None start with reduced motion.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal view)

## Ripples shown at once (the size of the shaders' array): a team of five and one to spare.
const MOST: int = 6
## Seconds one ripple takes to spread and fade.
const SECONDS: float = 2.6
## Furthest from the centre a ripple starts, so it is always seen.
const REACH: float = 0.85
## How hard the Drone hits the water (a person is 1).
const DRONE_STRENGTH: float = 1.7

## Point, age (seconds) and strength of each ripple running, oldest first.
var _running: Array[Vector4] = []


## Starts a ripple at [param point], [param strength] times a person's, dropping the oldest when
## there are too many.
func add(point: Vector2, strength: float = 1.0) -> void:
	if not Settings.get_bool(&"display", &"ambient_movement"):
		return
	var at: Vector2 = point.limit_length(REACH)
	_running.append(Vector4(at.x, at.y, 0.0, strength))
	if _running.size() > MOST:
		_running.pop_front()


## Ages every ripple by [param delta] seconds and forgets those that have faded.
func advance(delta: float) -> void:
	for i: int in _running.size():
		_running[i].z += delta
	_running = _running.filter(func(r: Vector4) -> bool: return r.z < SECONDS)


## Stops every ripple (the horizon closed).
func clear() -> void:
	_running.clear()


## How many ripples run now.
func count() -> int:
	return _running.size()


## The shaders' array: x and y the point, z how far the ripple has run (0 to 1; -1 for none), w
## its strength.
func packed() -> PackedVector4Array:
	var out := PackedVector4Array()
	for i: int in MOST:
		if i >= _running.size():
			out.append(Vector4(0, 0, -1, 0))
			continue
		var r: Vector4 = _running[i]
		out.append(Vector4(r.x, r.y, r.z / SECONDS, r.w))
	return out
