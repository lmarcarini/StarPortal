class_name PersonFace
extends RefCounted
## Gives a 3D head the proportions of the same person's drawn portrait (trial, 2026-12-29). The
## heights of the brow, nose, mouth and chin and the width of the face from the crown to the chin
## are measures of [PortraitHead], which the drawn portrait is painted from; the model's own are
## read off its head, and everything on the head is moved from the one to the other. So the two
## pictures of a person cannot drift apart. Used once, when the person's mesh is built.
## Bible: docs/content/portraits.md ("How the Godot painter works")

## Metres for one pixel of the drawn portrait, by sex.
const PIXEL: Dictionary[bool, float] = {false: 0.0049, true: 0.0047}
## The face below the eyes and the skull over them are lower than drawn: a drawn face is long.
const SHORTER := Vector2(0.8, 0.93)
## How far each measure goes from the model's own to the drawn one: a hint of the drawing keeps a
## person's own face, and all of it makes a mask. Only the crown takes most of it.
const DRAWN: float = 0.4
const DRAWN_WIDTH: float = 0.4
const DRAWN_CROWN: float = 0.9
## How much of the drawn head's width is taken: a drawing is a little wider than a head seen in
## the round.
const WIDE: float = 0.93
## Places on the head's paint (tools/people/paint.py) of the landmarks: across and up.
const PLACES: Dictionary[String, Vector2] = {
	"brow": Vector2(0.31, 7.54),
	"nose": Vector2(0.0, 6.87),
	"mouth": Vector2(0.0, 6.605),
	"chin": Vector2(0.0, 6.2),
}
## Rows of the drawn portrait the width is read at.
const ROWS: Array[int] = [16, 24, 32, 39, 45, 50, 54, 58, 61]
## Only what is before this depth, in metres, is face and not ear.
const EAR_DEPTH: float = 0.066
const WIDTH_RANGE := Vector2(0.76, 1.22)
## The skull over the eyes is made no narrower than this, or it comes to a point.
const SKULL: float = 0.98
## A face narrows to these shares of its width at the jaw's corner and at the chin.
const HER_JAW := Vector2(0.93, 0.85)
const HIS_JAW := Vector2(1.0, 0.95)
## Below the chin the neck takes up the change over this many metres.
const NECK: float = 0.07

var _from := PackedFloat32Array()
var _to := PackedFloat32Array()
var _slopes := PackedFloat32Array()
var _shares := PackedFloat32Array()
var _halves := PackedFloat32Array()
var _heights := PackedFloat32Array()


## The change for [param record], whose model's head and eyes are at [param head] (with the paint's
## [param uvs]) and [param eyes].
static func make(
	record: Dictionary, head: PackedVector3Array, uvs: PackedVector2Array, eyes: PackedVector3Array
) -> PersonFace:
	var face := PersonFace.new()
	var drawn: PortraitHead = PortraitCanvas.new(record).head
	var pixel: float = PIXEL[drawn.female]
	var eye: float = 0.0
	for point: Vector3 in eyes:
		eye += point.y / eyes.size()
	var brow_rows: float = 6.0 if drawn.female else 4.6
	var crown: float = 0.0
	for point: Vector3 in head:
		crown = maxf(crown, point.y)
	face._pin(_height(head, uvs, "chin"), eye - (drawn.chin - PortraitHead.EYE) * pixel * SHORTER.x)
	face._pin(
		_height(head, uvs, "mouth"), eye - (drawn.mouth_y - PortraitHead.EYE) * pixel * SHORTER.x
	)
	face._pin(
		_height(head, uvs, "nose"), eye - (drawn.nose_y - PortraitHead.EYE) * pixel * SHORTER.x
	)
	face._pin(eye, eye)
	face._pin(_height(head, uvs, "brow"), eye + brow_rows * pixel)
	var top: float = (PortraitHead.EYE - PortraitHead.TOP) * pixel * SHORTER.y
	face._pin(crown, eye + top, DRAWN_CROWN)
	face._find_slopes()
	face._measure_widths(drawn, head, eye)
	return face


## The new height of the chin.
func chin() -> float:
	return _to[0]


## The height of the eyes, which stays.
func eyes() -> float:
	return _to[3]


## Moves [param points] and turns [param facing] with them, from index [param start].
func move(points: PackedVector3Array, facing: PackedVector3Array, start: int = 0) -> void:
	for i: int in range(start, points.size()):
		var at: Vector3 = points[i]
		if at.y < _from[0] - NECK:
			continue
		var up: float = _raised(at.y)
		var stretch: float = maxf(0.3, (_raised(at.y + 0.002) - up) / 0.002)
		var wide: float = _widened(up, absf(at.x))
		points[i] = Vector3(at.x * wide, up, at.z)
		var way: Vector3 = facing[i]
		facing[i] = Vector3(way.x / wide, way.y / stretch, way.z).normalized()


static func _height(head: PackedVector3Array, uvs: PackedVector2Array, place: String) -> float:
	var at: Vector2 = PLACES[place]
	var best: float = INF
	var out: float = 0.0
	for i: int in head.size():
		var seen := Vector2(uvs[i].x * 2.2 - 1.1, 8.7 - uvs[i].y * 3.6)
		var gap: float = seen.distance_squared_to(at)
		if gap < best:
			best = gap
			out = head[i].y + (at.y - seen.y) * 0.1
	return out


func _pin(from: float, to: float, drawn: float = DRAWN) -> void:
	_from.append(from)
	_to.append(lerpf(from, to, drawn))


## Slopes of a smooth curve through the pins that never turns back (Fritsch and Carlson).
func _find_slopes() -> void:
	var count: int = _from.size()
	var steps := PackedFloat32Array()
	for i: int in count - 1:
		steps.append((_to[i + 1] - _to[i]) / (_from[i + 1] - _from[i]))
	_slopes.append(1.0)
	for i: int in range(1, count - 1):
		_slopes.append(2.0 * steps[i - 1] * steps[i] / maxf(steps[i - 1] + steps[i], 0.001))
	_slopes.append(1.0)


## The new height of [param y].
func _raised(y: float) -> float:
	var last: int = _from.size() - 1
	if y >= _from[last]:
		return _to[last] + y - _from[last]
	if y <= _from[0]:
		var share: float = smoothstep(_from[0] - NECK, _from[0], y)
		return y + (_to[0] - _from[0]) * share
	var i: int = 0
	while y > _from[i + 1]:
		i += 1
	var wide: float = _from[i + 1] - _from[i]
	var t: float = (y - _from[i]) / wide
	var low: float = _to[i] + _slopes[i] * wide / 3.0
	var high: float = _to[i + 1] - _slopes[i + 1] * wide / 3.0
	return bezier_interpolate(_to[i], low, high, _to[i + 1], t)


## Reads the model's half-width at each of [constant ROWS] and how much wider the drawn one is.
func _measure_widths(drawn: PortraitHead, head: PackedVector3Array, eye: float) -> void:
	var pixel: float = PIXEL[drawn.female]
	for row: int in ROWS:
		var share: float = SHORTER.x if row > PortraitHead.EYE else SHORTER.y
		var y: float = eye - (row - PortraitHead.EYE) * pixel * share
		var half: float = 0.01
		for point: Vector3 in head:
			if point.z > EAR_DEPTH and absf(_raised(point.y) - y) < pixel * 1.6:
				half = maxf(half, absf(point.x))
		var wanted: float = (drawn.right_at(row) - drawn.left_at(row)) * 0.5 * pixel * WIDE
		_heights.append(y)
		_halves.append(half)
		var taken: float = clampf(wanted / half, WIDTH_RANGE.x, WIDTH_RANGE.y)
		if row < PortraitHead.EYE - 8:
			taken = maxf(taken, SKULL)
		var kept: float = lerpf(1.0, taken, DRAWN_WIDTH)
		var jaw: Vector2 = HER_JAW if drawn.female else HIS_JAW
		kept *= lerpf(1.0, jaw.x, smoothstep(PortraitHead.EYE, 54.0, row))
		kept *= lerpf(1.0, jaw.y / jaw.x, smoothstep(50.0, 61.0, row))
		_shares.append(kept)


## How much wider a point at the new height [param y], [param across] from the middle, becomes.
## The features keep more of their own width than the outline does.
func _widened(y: float, across: float) -> float:
	var last: int = ROWS.size() - 1
	var share: float = _shares[0]
	var half: float = _halves[0]
	if y <= _heights[last]:
		var gone: float = smoothstep(_heights[last] - NECK, _heights[last], y)
		share = lerpf(1.0, _shares[last], gone)
		half = _halves[last]
	elif y < _heights[0]:
		var i: int = 0
		while y < _heights[i + 1]:
			i += 1
		var t: float = smoothstep(_heights[i], _heights[i + 1], y)
		share = lerpf(_shares[i], _shares[i + 1], t)
		half = lerpf(_halves[i], _halves[i + 1], t)
	var out_from: float = smoothstep(0.25, 0.85, across / half)
	# Hair that hangs beside the jaw does not follow it in.
	var beside: float = smoothstep(1.08, 1.4, across / half) * float(y < _heights[3])
	var outer: float = lerpf(share, maxf(share, 1.0), beside)
	return lerpf(lerpf(1.0, share, 0.45), outer, out_from)
