class_name PersonFigure
extends RefCounted
## One person drawn in the 3D base (M16-13): the StaffSprite3D (made when the person first shows
## on the level shown), where they are now and where they stood a frame ago, the glide that
## carries them from where they were drawn to a new place (from a spot to the corridor and back)
## along the base's paths (the [member trail] of cell centres through the doors, so a glide never
## cuts through a wall or outside the base; owner playtest 2026-12-09), and the pose and
## direction last given to the sprite, so the sprite is touched only when something changes.
## Data and small steps; BasePeople3D owns the rules.
## Design: docs/content/base-3d.md section 4

## Metres a second a figure glides to a new place, at least.
const GLIDE_SPEED: float = 3.0
## Seconds a glide takes at most: a longer one, or one after a walking person, goes faster.
const GLIDE_SECONDS: float = 0.6
## Below this many metres squared a frame's move is standing still.
const STILL: float = 0.000001
## Facing codes: front, back, side facing right on screen, side facing left.
const FRONT: int = 0
const BACK: int = 1
const RIGHT: int = 2
const LEFT: int = 3
const _SIDES: Array[String] = ["front", "back", "side", "side"]

## The sprite, or null until the person is first shown.
var sprite: StaffSprite3D = null
## Where the person stands (a Stand), or null when walking or in a hall.
var stand: PeopleSpots.Stand = null
## Where the figure is drawn, in the world.
var shown: Vector3 = Vector3.ZERO
## The way the figure faces, a world vector.
var face: Vector3 = Vector3(0.0, 0.0, 1.0)
## World points the glide passes through before it closes on the target (cell centres and cell
## borders on the path between where the figure was and where it goes); the caller lays it with
## [member retarget] and lengthens it while the target moves on.
var trail: PackedVector3Array = PackedVector3Array()
## The cell (x, y, level) the trail leads into.
var trail_end: Vector3i = Vector3i.ZERO
## True while the figure glides to its target; false once it sits on it.
var gliding: bool = false
## True when the figure has no place yet or must jump to its target (a level change, a load).
var fresh: bool = true
## True when the figure must glide from where it is to a new target.
var retarget: bool = false
## The sprite was last made visible.
var visible: bool = false

var _pose: String = ""
# Seconds left for the glide to reach its target.
var _left: float = 0.0
var _code: int = -1


## Draws the figure at [param target] after [param delta] seconds: the glide closes in, and a
## fresh figure jumps. Returns the metres moved this frame, squared.
func advance(target: Vector3, delta: float) -> float:
	if fresh:
		trail.clear()
		gliding = false
		fresh = false
		retarget = false
		shown = target
		return 0.0
	if retarget:
		retarget = false
		gliding = true
		_left = GLIDE_SECONDS
	var next: Vector3 = _glide(target, delta) if gliding else target
	var moved: float = next.distance_squared_to(shown)
	if moved > STILL:
		face = (next - shown).normalized()
	shown = next
	return moved


## The point [param delta] seconds further along the trail, then toward [param target]; the glide
## ends on the target, at the latest when its time is up, however fast the target walks away.
func _glide(target: Vector3, delta: float) -> Vector3:
	if _left <= delta:
		trail.clear()
		gliding = false
		return target
	var budget: float = maxf(GLIDE_SPEED, _length_to(target) / _left) * delta
	_left -= delta
	var at: Vector3 = shown
	while not trail.is_empty():
		var gap: float = at.distance_to(trail[0])
		if gap > budget:
			return at.move_toward(trail[0], budget)
		budget -= gap
		at = trail[0]
		trail.remove_at(0)
	if at.distance_to(target) > budget:
		return at.move_toward(target, budget)
	gliding = false
	return target


func _length_to(target: Vector3) -> float:
	var total: float = 0.0
	var at: Vector3 = shown
	for point: Vector3 in trail:
		total += at.distance_to(point)
		at = point
	return total + at.distance_to(target)


## Gives the sprite [param pose], turned to the camera whose basis is [param basis] while facing
## [member face]; only when the pose or the turned direction changed.
func pose_to(pose: String, basis: Basis) -> void:
	if sprite == null:
		return
	var code: int = direction_code(face, basis)
	if pose == _pose and code == _code:
		return
	_pose = pose
	_code = code
	sprite.set_pose(pose, _SIDES[code], code == LEFT)


## The facing code of someone facing [param way] seen by a camera with [param basis]: side when
## the move is mostly across the screen (as StaffSprite3D.direction_of), else front or back.
static func direction_code(way: Vector3, basis: Basis) -> int:
	var right: float = way.dot(basis.x)
	var toward: float = way.dot(basis.z)
	var flat: float = sqrt(right * right + toward * toward)
	if flat > 0.0 and absf(right) / flat >= StaffSprite3D.SIDE_SHARE:
		return LEFT if right < 0.0 else RIGHT
	return FRONT if toward > 0.0 else BACK
