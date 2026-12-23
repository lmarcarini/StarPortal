class_name BodyShape
extends RefCounted
## A 128×256 yes-or-no shape for the full-body sprite, stored as bit rows (two 64-bit words a
## row: columns 0..63, then 64..127), so joining and cutting shapes costs a few integer
## operations a row. Shapes are built from measures in units: one unit is SCALE pixels, and a
## whole number is the middle of that unit's pixels, so halves and fractions are allowed.
## Bible: docs/content/portraits.md ("Full body")

## Canvas size in pixels, and pixels per unit.
const W: int = 128
const H: int = 256
const SCALE: int = 2
const WORD: int = 64
const _NOT_TOP_BIT: int = 0x7FFFFFFFFFFFFFFF

## Column of the only set bit of a word.
static var _bit_index: Dictionary[int, int] = {}

## Two words per row, row y at 2y (left half) and 2y + 1 (right half).
var rows := PackedInt64Array()
## First and last row that may hold pixels (top > bottom when the shape is empty).
var top: int = H
var bottom: int = -1


func _init() -> void:
	rows.resize(H * 2)


## The units from ([param x0], [param y0]) to ([param x1], [param y1]), both included.
static func rect(x0: float, y0: float, x1: float, y1: float) -> BodyShape:
	var shape := BodyShape.new()
	for y: int in range(maxi(0, pixel(y0)), mini(H - 1, pixel(y1) + 1) + 1):
		shape.set_span(y, pixel(x0), pixel(x1) + 1)
	return shape


## An ellipse centred on ([param x], [param y]) reaching [param rx] and [param ry] units.
static func ellipse(x: float, y: float, rx: float, ry: float) -> BodyShape:
	var shape := BodyShape.new()
	var middle := Vector2(x, y) * SCALE + Vector2(0.5, 0.5)
	var reach := Vector2(rx, ry) * SCALE + Vector2(1.0, 1.0)
	for row: int in range(ceili(middle.y - reach.y), floori(middle.y + reach.y) + 1):
		var t: float = (row - middle.y) / reach.y
		var half: float = reach.x * sqrt(maxf(0.0, 1.0 - t * t))
		shape.set_span(row, ceili(middle.x - half), floori(middle.x + half))
	return shape


## A filled polygon through [param points] (units, measured at the units' corners), its corners
## rounded [param soften] times.
static func poly(points: PackedVector2Array, soften: int = 0) -> BodyShape:
	var shape := BodyShape.new()
	var line: PackedVector2Array = points
	for i: int in soften:
		line = _softer(line)
	var low: float = line[0].y
	var high: float = low
	for point: Vector2 in line:
		low = minf(low, point.y)
		high = maxf(high, point.y)
	for y: int in range(maxi(0, floori(low * SCALE)), mini(H - 1, ceili(high * SCALE)) + 1):
		var found: PackedFloat32Array = _crossings(line, (y + 0.5) / SCALE)
		for i: int in range(0, found.size() - 1, 2):
			shape.set_span(y, ceili(found[i] * SCALE - 0.5), ceili(found[i + 1] * SCALE - 0.5) - 1)
	return shape


## A round, tapering limb through [param joints]: each is (x, y, radius) in units.
static func limb(joints: Array[Vector3]) -> BodyShape:
	var shape := BodyShape.new()
	for i: int in joints.size() - 1:
		shape._add_segment(joints[i], joints[i + 1])
	return shape


## The pixel column or row where unit [param unit] starts.
static func pixel(unit: float) -> int:
	return floori(unit * SCALE)


## Pixels in this shape or [param other].
func union(other: BodyShape) -> BodyShape:
	var out: BodyShape = _copy()
	out.add(other)
	return out


## Adds the pixels of [param other] to this shape.
func add(other: BodyShape) -> void:
	for i: int in range(other.top * 2, other.bottom * 2 + 2):
		rows[i] |= other.rows[i]
	top = mini(top, other.top)
	bottom = maxi(bottom, other.bottom)


## Pixels in this shape and not in [param other].
func minus(other: BodyShape) -> BodyShape:
	var out: BodyShape = _copy()
	for i: int in range(maxi(top, other.top) * 2, mini(bottom, other.bottom) * 2 + 2):
		out.rows[i] &= ~other.rows[i]
	return out


## The part of this shape above unit row [param y].
func above(y: float) -> BodyShape:
	var out: BodyShape = _copy()
	for i: int in range(maxi(top, pixel(y)) * 2, bottom * 2 + 2):
		out.rows[i] = 0
	out.bottom = mini(bottom, pixel(y) - 1)
	return out


## Sets the pixels [param x0]..[param x1] of row [param y], clipped to the canvas.
func set_span(y: int, x0: int, x1: int) -> void:
	var a: int = maxi(0, x0)
	var b: int = mini(W - 1, x1)
	if y < 0 or y >= H or a > b:
		return
	if a < WORD:
		rows[y * 2] |= _mask(a, mini(b, WORD - 1))
	if b >= WORD:
		rows[y * 2 + 1] |= _mask(maxi(a, WORD) - WORD, b - WORD)
	top = mini(top, y)
	bottom = maxi(bottom, y)


## True when the pixel ([param x], [param y]) is set.
func has(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= W or y >= H:
		return false
	return (rows[y * 2 + x / WORD] >> (x % WORD)) & 1 == 1


## The runs of set pixels of row [param y]: first column, last column, first column, ...
func runs(y: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var a: int = rows[y * 2]
	var b: int = rows[y * 2 + 1]
	if a | b == 0:
		return out
	var starts: PackedInt32Array = columns(a & ~(a << 1), b & ~((b << 1) | (1 if a < 0 else 0)))
	var carry: int = (b & 1) << (WORD - 1)
	var ends: PackedInt32Array = columns(
		a & ~(((a >> 1) & _NOT_TOP_BIT) | carry), b & ~((b >> 1) & _NOT_TOP_BIT)
	)
	for i: int in starts.size():
		out.append(starts[i])
		out.append(ends[i])
	return out


## The columns set in the row words [param left] and [param right], in order.
static func columns(left: int, right: int) -> PackedInt32Array:
	if _bit_index.is_empty():
		for i: int in WORD:
			_bit_index[1 << i] = i
	var out := PackedInt32Array()
	while left != 0:
		var bit: int = left & -left
		out.append(_bit_index[bit])
		left ^= bit
	while right != 0:
		var bit: int = right & -right
		out.append(_bit_index[bit] + WORD)
		right ^= bit
	return out


## The columns of row [param y] with nothing set [param down] rows further down (up when
## negative).
func open_columns(y: int, down: int) -> PackedInt32Array:
	var a: int = rows[y * 2]
	var b: int = rows[y * 2 + 1]
	var other: int = y + down
	if other >= 0 and other < H:
		a &= ~rows[other * 2]
		b &= ~rows[other * 2 + 1]
	return columns(a, b)


func _copy() -> BodyShape:
	var out := BodyShape.new()
	out.rows = rows.duplicate()
	out.top = top
	out.bottom = bottom
	return out


## Adds the hull of the circles [param a] and [param b] (x, y, radius in units).
func _add_segment(a: Vector3, b: Vector3) -> void:
	var from := Vector2(a.x, a.y) * SCALE + Vector2(0.5, 0.5)
	var to := Vector2(b.x, b.y) * SCALE + Vector2(0.5, 0.5)
	var ra: float = (a.z + 0.3) * SCALE
	var rb: float = (b.z + 0.3) * SCALE
	var sides: PackedVector2Array = _tangents(from, to, Vector2(ra, rb))
	for y: int in range(
		ceili(minf(from.y - ra, to.y - rb)), floori(maxf(from.y + ra, to.y + rb)) + 1
	):
		var span := Vector2(INF, -INF)
		span = _circle_span(span, from, ra, y)
		span = _circle_span(span, to, rb, y)
		for i: int in range(0, sides.size(), 2):
			var p: Vector2 = sides[i]
			var q: Vector2 = sides[i + 1]
			if (y - p.y) * (y - q.y) <= 0.0 and p.y != q.y:
				var x: float = p.x + (q.x - p.x) * (y - p.y) / (q.y - p.y)
				span = Vector2(minf(span.x, x), maxf(span.y, x))
		if span.x <= span.y:
			set_span(y, ceili(span.x), floori(span.y))


## The two lines touching both circles (pairs of points); none when one holds the other.
static func _tangents(from: Vector2, to: Vector2, radii: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var length: float = from.distance_to(to)
	if length <= absf(radii.x - radii.y) + 0.001:
		return out
	var along: Vector2 = (to - from) / length
	var lean: float = (radii.x - radii.y) / length
	var across: Vector2 = along.orthogonal() * sqrt(1.0 - lean * lean)
	for normal: Vector2 in [along * lean + across, along * lean - across]:
		out.append(from + normal * radii.x)
		out.append(to + normal * radii.y)
	return out


static func _circle_span(span: Vector2, middle: Vector2, radius: float, y: int) -> Vector2:
	var dy: float = y - middle.y
	if absf(dy) > radius:
		return span
	var half: float = sqrt(radius * radius - dy * dy)
	return Vector2(minf(span.x, middle.x - half), maxf(span.y, middle.x + half))


static func _crossings(points: PackedVector2Array, y: float) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	for i: int in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		if (a.y <= y) != (b.y <= y):
			found.append(a.x + (y - a.y) * (b.x - a.x) / (b.y - a.y))
	found.sort()
	return found


## [param points] with every corner cut (Chaikin); a corner given twice stays sharp.
static func _softer(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		out.append(a.lerp(b, 0.25))
		out.append(a.lerp(b, 0.75))
	return out


## Bits [param a]..[param b] of a word set.
static func _mask(a: int, b: int) -> int:
	if b - a == WORD - 1:
		return -1
	return ((1 << (b - a + 1)) - 1) << a
