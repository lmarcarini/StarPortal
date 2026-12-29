class_name PersonFace
extends RefCounted
## Gives a 3D head the proportions of the same person's drawn portrait (trial, 2026-12-29). The
## heights of the brow, nose, mouth and chin and the width of the face from the crown to the chin
## are measures of [PortraitHead], which the drawn portrait is painted from; the model's own are
## read off its head, and everything on the head is moved from the one to the other. Under
## the eyes the outline is one even curve ([constant HERS], [constant HIS]). Used once, when the
## person's mesh is built.
## Bible: docs/content/portraits.md ("How the Godot painter works")

## Metres for one pixel of the drawn portrait, by sex.
const PIXEL: Dictionary[bool, float] = {false: 0.0049, true: 0.0047}
## The face below the eyes and the skull over them are lower than drawn: a drawn face is long.
const SHORTER := Vector2(0.8, 0.93)
## How far each measure goes from the model's own to the drawn one: a hint of the drawing keeps a
## person's own face, and all of it makes a mask. Only the crown takes most of it.
const DRAWN: float = 0.4
const DRAWN_CROWN: float = 0.9
## Where the nose and the mouth are between the eyes (0) and the chin (1), before the drawing's own
## small difference, and what the drawn portraits' are on average.
const NOSE := Vector2(0.49, 0.45)
const MOUTH := Vector2(0.69, 0.68)
## How much of the drawn head's width is taken: a drawing is a little wider than a head seen in
## the round.
const WIDE: float = 0.93
## The outline from the eyes to the chin, as shares of the width at the eyes: one even curve, as in
## the owner's reference picture (2026-12-29).
const DOWN: Array[float] = [0.18, 0.36, 0.52, 0.66, 0.78, 0.88, 0.96, 1.02]
const HERS: Array[float] = [0.98, 0.915, 0.815, 0.7, 0.585, 0.475, 0.375, 0.29]
const HIS: Array[float] = [0.985, 0.93, 0.85, 0.75, 0.65, 0.545, 0.435, 0.33]
## What a jaw of the record adds to the outline at its corner.
const JAWS: Dictionary[String, float] = {"narrow": -0.05, "broad": 0.06, "angular": 0.025}
## Places on the head's paint (tools/people/paint.py) of the landmarks: across and up.
const PLACES: Dictionary[String, Vector2] = {
	"brow": Vector2(0.31, 7.54),
	"nose": Vector2(0.0, 6.87),
	"mouth": Vector2(0.0, 6.605),
	"chin": Vector2(0.0, 6.2),
}
## Rows of the drawn portrait the skull's width is read at.
const ROWS: Array[int] = [16, 24, 32, 39]
## Only what is before this depth, in metres, is face and not ear; and chin and not neck.
const EAR_DEPTH: float = 0.066
const CHIN_DEPTH: float = 0.09
## The neck, behind the first of these, is not rounded off with the jaw.
const NAPE := Vector2(0.025, 0.06)
## Skin past this share of the width is rounded off, so that nothing stands out of the outline.
const ROUND: float = 0.8
const WIDTH_RANGE := Vector2(0.76, 1.22)
## The skull over the eyes is made no narrower than this, or it comes to a point.
const SKULL: float = 0.98
## Half the height, in metres, of the band a width is read over.
const BAND: float = 0.0065
## No part of the outline is stretched past this.
const STRETCH := Vector2(0.55, 1.4)
## Below the chin the neck takes up the change over this many metres.
const NECK: float = 0.07
## And over this many its width is its own again.
const THROAT: float = 0.022

var _from := PackedFloat32Array()
var _to := PackedFloat32Array()
var _slopes := PackedFloat32Array()
var _shares := PackedFloat32Array()
var _halves := PackedFloat32Array()
var _heights := PackedFloat32Array()
## The model's face at the new heights, to read its widths from.
var _front := PackedVector3Array()


## The change for [param record], whose model's head and eyes are at [param head] (with the paint's
## [param uvs]) and [param eyes]. Points past the last of the uvs only show the head's width.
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
	var long: float = eye - _height(head, uvs, "chin")
	long = lerpf(long, (drawn.chin - PortraitHead.EYE) * pixel * SHORTER.x, DRAWN)
	var rows: float = drawn.chin - PortraitHead.EYE
	var nose: float = NOSE.x + ((drawn.nose_y - PortraitHead.EYE) / rows - NOSE.y) * DRAWN
	var mouth: float = MOUTH.x + ((drawn.mouth_y - PortraitHead.EYE) / rows - MOUTH.y) * DRAWN
	face._pin(_height(head, uvs, "chin"), eye - long, 1.0)
	face._pin(_height(head, uvs, "mouth"), eye - long * mouth, 1.0)
	face._pin(_height(head, uvs, "nose"), eye - long * nose, 1.0)
	face._pin(eye, eye)
	face._pin(_height(head, uvs, "brow"), eye + brow_rows * pixel)
	var top: float = (PortraitHead.EYE - PortraitHead.TOP) * pixel * SHORTER.y
	face._pin(crown, eye + top, DRAWN_CROWN)
	face._find_slopes()
	for point: Vector3 in head:
		if point.z > EAR_DEPTH:
			face._front.append(Vector3(point.x, face._raised(point.y), point.z))
	face._measure_skull(drawn, eye)
	face._measure_jaw(record, eye, long)
	return face


## The new height of the chin.
func chin() -> float:
	return _to[0]


## The height of the eyes, which stays.
func eyes() -> float:
	return _to[3]


## Moves [param points] and turns [param facing] with them, which with a
## [param fit] over 0 is rounded off to that share of the outline, as skin (1) and beards are.
func move(points: PackedVector3Array, facing: PackedVector3Array, fit: float = 0.0) -> void:
	for i: int in points.size():
		var at: Vector3 = points[i]
		if at.y < _from[0] - NECK:
			continue
		var up: float = _raised(at.y)
		var stretch: float = maxf(0.3, (_raised(at.y + 0.002) - up) / 0.002)
		var ahead: float = smoothstep(NAPE.x, NAPE.y, at.z) if fit > 0.0 else -1.0
		var wide: float = _widened(up, absf(at.x) / maxf(fit, 1.0), ahead)
		points[i] = Vector3(at.x * wide, up, at.z)
		var way: Vector3 = facing[i]
		facing[i] = Vector3(way.x / wide, way.y / stretch, way.z).normalized()


static func _height(head: PackedVector3Array, uvs: PackedVector2Array, place: String) -> float:
	var at: Vector2 = PLACES[place]
	var best: float = INF
	var out: float = 0.0
	for i: int in uvs.size():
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
func _measure_skull(drawn: PortraitHead, eye: float) -> void:
	var pixel: float = PIXEL[drawn.female]
	for row: int in ROWS:
		var y: float = eye - (row - PortraitHead.EYE) * pixel * SHORTER.y
		var half: float = _half_at(y, EAR_DEPTH)
		var wanted: float = (drawn.right_at(row) - drawn.left_at(row)) * 0.5 * pixel * WIDE
		var taken: float = clampf(wanted / half, WIDTH_RANGE.x, WIDTH_RANGE.y)
		if row < PortraitHead.EYE - 8:
			taken = maxf(taken, SKULL)
		_add_width(y, half, lerpf(1.0, taken, DRAWN))


## The same from the eyes to the chin, [param long] metres under them, for the outline wanted.
func _measure_jaw(record: Dictionary, eye: float, long: float) -> void:
	var outline: Array[float] = HERS if record.get("sex") == "female" else HIS
	var corner: float = JAWS.get(str(record.get("jaw", "")), 0.0)
	var across: float = _halves[-1] * _shares[-1]
	for i: int in DOWN.size():
		var y: float = eye - long * DOWN[i]
		var depth: float = lerpf(EAR_DEPTH, CHIN_DEPTH, smoothstep(0.4, 1.0, DOWN[i]))
		var half: float = _half_at(y, depth)
		var wanted: float = outline[i] + corner * sin(minf(DOWN[i], 1.0) * PI * 0.72)
		_add_width(y, half, clampf(across * wanted / half, STRETCH.x, STRETCH.y))


func _add_width(y: float, half: float, share: float) -> void:
	_heights.append(y)
	_halves.append(half)
	_shares.append(share)


## The half-width of the face at the new height [param y], before the depth [param depth].
func _half_at(y: float, depth: float) -> float:
	var half: float = 0.01
	for point: Vector3 in _front:
		if point.z > depth and absf(point.y - y) < BAND:
			half = maxf(half, absf(point.x))
	return half


## How much wider a point at the new height [param y], [param across] from the middle, becomes.
## The features keep more of their own width than the outline does; [param skin] is how far the
## point is rounded off to it, under 0 for hair.
func _widened(y: float, across: float, skin: float) -> float:
	var last: int = _heights.size() - 1
	var share: float = _shares[0]
	var half: float = _halves[0]
	var eye: int = ROWS.size() - 1
	# From the ears' lobes down.
	var hold: float = 1.0 - smoothstep(_heights[eye + 4], _heights[eye + 2], y)
	if y <= _heights[last]:
		var gone: float = smoothstep(_heights[last] - THROAT, _heights[last], y)
		share = lerpf(1.0, _shares[last], gone)
		half = _halves[last]
		hold = gone
	elif y < _heights[0]:
		var i: int = 0
		while y < _heights[i + 1]:
			i += 1
		var t: float = (y - _heights[i]) / (_heights[i + 1] - _heights[i])
		share = lerpf(_shares[i], _shares[i + 1], t)
		half = lerpf(_halves[i], _halves[i + 1], t)
	var part: float = across / half
	var inner: float = lerpf(1.0, share, 0.55)
	if skin >= 0.0:
		var kept: float = part
		if part > ROUND:
			kept = 1.0 - (1.0 - ROUND) * exp((ROUND - part) / (1.0 - ROUND))
		var even: float = lerpf(1.0, kept / maxf(part, 0.001), hold * skin)
		return lerpf(inner, share, smoothstep(0.25, 0.85, part)) * even
	# Hair that hangs beside the jaw does not follow it in.
	var beside: float = smoothstep(0.9, 1.08, part) * (1.0 if y < _heights[last] else hold)
	return lerpf(inner, lerpf(share, 1.0, beside), smoothstep(0.25, 0.85, part))
