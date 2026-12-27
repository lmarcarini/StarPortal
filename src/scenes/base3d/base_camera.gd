class_name BaseCamera
extends Camera3D
## The Base view's camera (M16-10): orthographic, 50 degrees down, turned in 90 degree steps
## (tweened), zoomed between a whole level and about two rooms, panned over the level and kept
## inside its bounds. Orthographic because the owner's mock-up reads as a near-orthographic
## three-quarter view: rooms keep their size across the screen, so a plan reads like a plan.
## Quarter 0 looks from the south-east; quarter q turns the camera by -90 degrees times q about
## the vertical axis, as ShellRules expects. Its parent must have no transform.
## The camera holds no base state.
## Design: docs/content/base-3d.md section 2

## Emitted when a turn ends, with the new quarter (0..3).
signal turn_finished(quarter: int)

## Pitch of the view, degrees down from the horizon.
const PITCH_DEG: float = 50.0
## Distance from the target along the view axis, metres (ortho: only clipping depends on it).
const DISTANCE: float = 120.0
## Width, metres, of the ground seen at the closest zoom (about two rooms).
const CLOSE_WIDTH_M: float = 21.0
## Seconds a 90 degree turn takes.
const TURN_SECONDS: float = 0.35
## Fraction of the zoom range one wheel notch moves.
const ZOOM_STEP: float = 0.12

## Ground point looked at (y 0).
var target: Vector3 = Vector3.ZERO
## Level bounds on the ground, metres (x, z); the target is kept inside.
var bounds: Rect2 = Rect2(-1.5, -1.5, 96.0, 54.0)

var _yaw: float = 0.0
var _quarter: int = 0
var _zoom: float = 0.0
var _aspect: float = 16.0 / 9.0
var _tween: Tween = null


func _init() -> void:
	name = &"BaseCamera"
	projection = Camera3D.PROJECTION_ORTHOGONAL
	keep_aspect = Camera3D.KEEP_HEIGHT
	near = 1.0
	far = DISTANCE * 3.0
	_apply()


## The camera's yaw, radians (-PI/2 times the quarter, in between while turning).
func yaw() -> float:
	return _yaw


## The quarter the camera is at (the target of a turn that is running).
func quarter() -> int:
	return _quarter


## True while a turn is running.
func is_turning() -> bool:
	return _tween != null and _tween.is_running()


## Zoom: 0 shows the whole level, 1 about two rooms.
func zoom() -> float:
	return _zoom


## Sets the level's [param level_bounds] (ground rectangle, metres) and the viewport's
## [param aspect] (width / height), shows the whole level and centres on it.
func frame(level_bounds: Rect2, aspect: float) -> void:
	bounds = level_bounds
	_aspect = maxf(0.1, aspect)
	_zoom = 0.0
	target = Vector3(bounds.get_center().x, 0.0, bounds.get_center().y)
	_apply()


## Sets the viewport aspect (width / height).
func set_aspect(aspect: float) -> void:
	_aspect = maxf(0.1, aspect)
	_apply()


## Turns by [param step] quarters (+1 right, -1 left) with a tween; ignored while turning.
## Emits [signal turn_finished] at the end (not before).
func turn(step: int) -> void:
	if is_turning() or step == 0:
		return
	_quarter = posmod(_quarter + signi(step), 4)
	var to: float = _yaw - PI * 0.5 * signi(step)
	_tween = create_tween()
	_tween.tween_method(_set_yaw, _yaw, to, TURN_SECONDS).set_trans(Tween.TRANS_SINE)
	_tween.finished.connect(_on_turn_done)


## Turns at once, without a tween (tests, first show).
func snap_to(quarter_value: int) -> void:
	if _tween != null:
		_tween.kill()
	_quarter = posmod(quarter_value, 4)
	_yaw = -PI * 0.5 * _quarter
	_apply()


## Moves the zoom by [param amount] of its range (positive zooms in).
func zoom_by(amount: float) -> void:
	_zoom = clampf(_zoom + amount, 0.0, 1.0)
	_apply()


## Zooms so the view shows [param metres] of height, or the whole level when that is less.
func zoom_to_height(metres: float) -> void:
	var whole: float = whole_size()
	var close: float = size_at(1.0)
	_zoom = 0.0 if whole <= close else clampf((whole - metres) / (whole - close), 0.0, 1.0)
	_apply()


## Pans by [param screen] (x right, y up the screen), metres; kept inside the bounds.
func pan(screen: Vector2) -> void:
	target += _right() * screen.x + _forward() * screen.y
	_apply()


## Orthographic size (metres of vertical view) at zoom [param z].
func size_at(z: float) -> float:
	var whole: float = whole_size()
	var close: float = CLOSE_WIDTH_M / _aspect
	return lerpf(whole, minf(close, whole), z)


## Size that shows the whole level at the current yaw.
func whole_size() -> float:
	var right: Vector3 = _right()
	var up: Vector3 = _forward()
	var across: float = 0.0
	var depth: float = 0.0
	for corner: Vector2 in _corners():
		var v: Vector3 = (
			Vector3(corner.x, 0.0, corner.y)
			- Vector3(bounds.get_center().x, 0.0, bounds.get_center().y)
		)
		across = maxf(across, absf(v.dot(right)))
		depth = maxf(depth, absf(v.dot(up)))
	var height_on_screen: float = depth * 2.0 * sin(deg_to_rad(PITCH_DEG)) + 6.0
	return maxf(height_on_screen, across * 2.0 / _aspect)


## The target clamped to the bounds. The slack shrinks as the view shows more of the level,
## so the whole-level zoom stays centred.
func clamped(point: Vector3) -> Vector3:
	var half: Vector2 = bounds.size * 0.5
	var view_half: float = size_at(_zoom) * _aspect * 0.5
	var slack: Vector2 = Vector2(
		maxf(0.0, half.x - view_half * 0.5), maxf(0.0, half.y - view_half * 0.5)
	)
	var c: Vector2 = bounds.get_center()
	return Vector3(
		clampf(point.x, c.x - slack.x, c.x + slack.x),
		0.0,
		clampf(point.z, c.y - slack.y, c.y + slack.y)
	)


## Screen right and screen up, on the ground.
func _right() -> Vector3:
	return Basis(Vector3.UP, _yaw) * Vector3(1.0, 0.0, -1.0).normalized()


func _forward() -> Vector3:
	return Basis(Vector3.UP, _yaw) * Vector3(-1.0, 0.0, -1.0).normalized()


func _corners() -> Array[Vector2]:
	return [
		bounds.position,
		Vector2(bounds.end.x, bounds.position.y),
		bounds.end,
		Vector2(bounds.position.x, bounds.end.y),
	]


func _set_yaw(value: float) -> void:
	_yaw = value
	_apply()


func _on_turn_done() -> void:
	_yaw = -PI * 0.5 * _quarter
	_apply()
	turn_finished.emit(_quarter)


func _apply() -> void:
	size = size_at(_zoom)
	target = clamped(target)
	var pitch: float = deg_to_rad(PITCH_DEG)
	var horizontal: Vector3 = Basis(Vector3.UP, _yaw) * Vector3(1.0, 0.0, 1.0).normalized()
	var offset: Vector3 = horizontal * cos(pitch) + Vector3.UP * sin(pitch)
	var at: Vector3 = target + offset * DISTANCE
	transform = Transform3D(Basis.looking_at(target - at, Vector3.UP), at)
