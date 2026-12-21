class_name HorizonRipples
extends RefCounted
## The ripples on the event horizon where people of a team step through (owner 2026-12-21): each
## starts at the point touched and spreads over the surface, like the Drone's splash. Points
## are in the horizon's own space (the centre is 0, the rim is 1). Feeds the `ripples` uniform of
## both horizon shaders (Ring3D, HorizonLayer). None start with reduced motion.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal view)

## Ripples shown at once (the size of the shaders' array): a team of five and one to spare.
const MOST: int = 6
## Seconds one ripple takes to spread and fade.
const SECONDS: float = 1.6
## Furthest from the centre a ripple starts, so it is always seen.
const REACH: float = 0.85

## Point and age (seconds) of each ripple running, oldest first.
var _running: Array[Vector3] = []


## Starts a ripple at [param point], dropping the oldest when there are too many.
func add(point: Vector2) -> void:
	if not Settings.get_bool(&"display", &"ambient_movement"):
		return
	var at: Vector2 = point.limit_length(REACH)
	_running.append(Vector3(at.x, at.y, 0.0))
	if _running.size() > MOST:
		_running.pop_front()


## Ages every ripple by [param delta] seconds and forgets those that have faded.
func advance(delta: float) -> void:
	for i: int in _running.size():
		_running[i].z += delta
	_running = _running.filter(func(r: Vector3) -> bool: return r.z < SECONDS)


## How many ripples run now.
func count() -> int:
	return _running.size()


## The shaders' array: x and y the point, z how far the ripple has run (0 to 1; -1 for none).
func packed() -> PackedVector3Array:
	var out := PackedVector3Array()
	for i: int in MOST:
		var live: bool = i < _running.size()
		var share: float = _running[i].z / SECONDS if live else -1.0
		out.append(Vector3(_running[i].x, _running[i].y, share) if live else Vector3(0, 0, share))
	return out
