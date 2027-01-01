class_name FaceLids
extends RefCounted
## Where the opening of a pair of eyes is, so that the upper lid can come down over the ball: the
## heights of both rims, as turns about the eyeball's middle, in steps from its inner to its outer
## corner. Used once, when a face's moves are made ([FaceMoves]).
## Bible: docs/content/portraits.md ("Moving faces")

## The steps from the inner to the outer corner of an eye.
const STEPS: int = 17
## The rim is looked for this far to the sides and above and below the middle, in radians.
const FAR := Vector2(1.1, 0.85)
## The middle of the opening is looked for within this, in steps of [constant GRID].
const NEAR := Rect2(-0.3, -0.3, 1.0, 0.6)
const GRID: float = 0.05
## An eye is about this much wider than it is tall, and its rim is looked for in so many directions.
const ASPECT: float = 2.0
const WAYS: int = 28
## The skin beside a corner that still gives a little, in radians.
const BESIDE: float = 0.16
## Over the upper rim, as far as the lid is stretched when it closes, in radians.
const STRETCH: float = 0.42
## Where the lids meet, from the lower rim (0) to the upper one.
const MEET: float = 0.12
## How far over the ball a lid bulges halfway, as a share of the ball: a move goes straight.
const BULGE: float = 0.10
## The same for the heavy lids of other peoples, which have fewer points.
const BULGE_COARSE: float = 0.20

var _marks: FaceMarks = null
## The corners' turns to the side, and the rims' heights between them.
var _inner: float = 0.0
var _outer: float = 0.0
var _low: PackedFloat32Array = []
var _high: PackedFloat32Array = []


## The opening of the eyes at [param marks] in the skin's [param points].
static func of(points: PackedVector3Array, marks: FaceMarks) -> FaceLids:
	var lids := FaceLids.new()
	lids._marks = marks
	var near := PackedVector2Array()
	var far: float = marks.ball * 1.16
	for point: Vector3 in points:
		var way: Vector3 = point - marks.eye
		if way.z <= 0.0 or way.length_squared() > far * far or way.length() < marks.ball * 0.9:
			continue
		var place: Vector2 = _turns(way)
		if absf(place.x) < FAR.x and absf(place.y) < FAR.y:
			near.append(place)
	lids._read_rims(_rim(near))
	return lids


## How far the point [param q] of the left side goes when the eye closes: [param q] itself when it
## is no part of a lid.
func closed(q: Vector3) -> Vector3:
	var way: Vector3 = q - _marks.eye
	var far: float = way.length() / _marks.ball
	if way.z <= 0.0 or far > 1.55 or far < 0.9:
		return q
	var place: Vector2 = _turns(way)
	var beside: float = maxf(_inner - place.x, place.x - _outer)
	if beside > BESIDE or _low.is_empty():
		return q
	var at: float = clampf(inverse_lerp(_inner, _outer, place.x), 0.0, 1.0) * (STEPS - 1)
	var step: int = mini(int(at), STEPS - 2)
	var high: float = lerpf(_high[step], _high[step + 1], at - step)
	var low: float = lerpf(_low[step], _low[step + 1], at - step)
	var meet: float = lerpf(low, high, MEET)
	var share: float = (1.0 - smoothstep(1.2, 1.55, far)) * (1.0 - smoothstep(0.0, BESIDE, beside))
	var turned: float = place.y
	if place.y > (low + high) * 0.5:
		turned += (meet - high) * share * clampf((high + STRETCH - place.y) / STRETCH, 0.0, 1.0)
	else:
		turned += (meet - low) * share * clampf((place.y - low + STRETCH) / STRETCH, 0.0, 1.0)
	var went: float = absf(turned - place.y)
	var bulge: float = BULGE if _marks.is_human else BULGE_COARSE
	var away: float = way.length() + _marks.ball * bulge * smoothstep(0.0, 0.5, went)
	var flat := Vector2(cos(place.x), sin(place.x)) * away
	return _marks.eye + Vector3(flat.y, flat.x * sin(turned), flat.x * cos(turned))


## The points of [param near] round the widest empty place, in order: the opening's rim.
static func _rim(near: PackedVector2Array) -> PackedVector2Array:
	var middle: Vector2 = _middle(near)
	var found: Dictionary[int, Vector2] = {}
	for place: Vector2 in near:
		var way: Vector2 = (place - middle) * Vector2(1.0, ASPECT)
		var at: int = int((way.angle() + PI) / TAU * WAYS) % WAYS
		var best: Vector2 = (found.get(at, Vector2.INF) - middle) * Vector2(1.0, ASPECT)
		if way.length_squared() < best.length_squared():
			found[at] = place
	var out := PackedVector2Array()
	for at: int in WAYS:
		if found.has(at):
			out.append(found[at])
	return out


static func _middle(near: PackedVector2Array) -> Vector2:
	var middle := Vector2.ZERO
	var widest: float = 0.0
	for row: int in int(NEAR.size.y / GRID) + 1:
		for column: int in int(NEAR.size.x / GRID) + 1:
			var spot: Vector2 = NEAR.position + Vector2(column, row) * GRID
			var free: float = INF
			for place: Vector2 in near:
				free = minf(free, ((place - spot) * Vector2(1.0, ASPECT)).length_squared())
			if free > widest:
				widest = free
				middle = spot
	return middle


## Reads the corners and the heights of both rims off the ring [param rim].
func _read_rims(rim: PackedVector2Array) -> void:
	if rim.size() < 4:
		return
	_inner = INF
	_outer = -INF
	for place: Vector2 in rim:
		_inner = minf(_inner, place.x)
		_outer = maxf(_outer, place.x)
	for step: int in STEPS:
		var x: float = lerpf(_inner, _outer, clampf(float(step) / (STEPS - 1), 0.001, 0.999))
		var low: float = INF
		var high: float = -INF
		for i: int in rim.size():
			var a: Vector2 = rim[i]
			var b: Vector2 = rim[(i + 1) % rim.size()]
			if (a.x - x) * (b.x - x) < 0.0:
				var y: float = lerpf(a.y, b.y, inverse_lerp(a.x, b.x, x))
				low = minf(low, y)
				high = maxf(high, y)
		_low.append(low)
		_high.append(high)


## The turns of [param way] from straight ahead: to the left, and up.
static func _turns(way: Vector3) -> Vector2:
	return Vector2(atan2(way.x, Vector2(way.y, way.z).length()), atan2(way.y, way.z))
