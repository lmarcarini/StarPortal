class_name FaceMoves
extends RefCounted
## What the face of a live portrait can do, as shapes of its mesh: the jaw drops, the mouth goes
## wide or round, smiles or turns down, the brows rise, knit or sadden, and the eyes close. Each is
## a soft push of the places of [FaceMarks], so the same moves work on every person and people.
## [method shapes] is long and touches no node, so it runs on another thread ([PersonJob]).
## [FaceActing] decides how far each goes.
## Bible: docs/content/portraits.md ("Moving faces")

## What a point is to the mouth: nothing that is known; of its roof or the upper lip; or of its
## floor or the lower lip.
enum Side { ANY, UPPER, LOWER }

## The moves, in the order of the mesh's shapes. "wide" under 0 is a round mouth, "raise" under 0
## lowers the brows, "blink" under 0 opens the eyes wide.
const NAMES: Array[StringName] = [
	&"jaw", &"wide", &"smile", &"frown", &"raise", &"knit", &"grieve", &"blink"
]
## How far the jaw turns, in radians.
const JAW: float = 0.17

var _marks: FaceMarks = null
var _lids: FaceLids = null


## The moves of the face at [param marks] with the skin's [param points].
static func of(marks: FaceMarks, points: PackedVector3Array) -> FaceMoves:
	var moves := FaceMoves.new()
	moves._marks = marks
	moves._lids = FaceLids.of(points, marks)
	return moves


## The shapes of the surface [param arrays] for ArrayMesh, one for each of [constant NAMES]: whole
## places, not ways to go, because the engine keeps only which way a shape's points face.
## [param is_solid]: its light follows the move (not hair, which keeps its own). [param sides]: the
## [enum Side] of each point; those it is too short for are told by where they are.
func shapes(
	arrays: Array, is_solid: bool, sides: PackedByteArray = PackedByteArray()
) -> Array[Array]:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var facing: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var out: Array[Array] = []
	for move: StringName in NAMES:
		var went := PackedVector3Array()
		went.resize(points.size())
		for i: int in points.size():
			var side: int = sides[i] if i < sides.size() else Side.ANY
			went[i] = went_by(move, points[i], facing[i], side)
		var turned: PackedVector3Array = _turned(arrays, went) if is_solid else facing
		for i: int in points.size():
			went[i] += points[i]
		var shape: Array = []
		shape.resize(Mesh.ARRAY_MAX)
		shape[Mesh.ARRAY_VERTEX] = went
		shape[Mesh.ARRAY_NORMAL] = turned
		out.append(shape)
	return out


## The [enum Side] of each point of a neutral head, [param piece], whose mouth is where
## [param marks] says. Read before the head's shapes are pushed: those can lift one lip past
## the other.
static func sides_of(piece: PersonPieces.Piece, marks: FaceMarks) -> PackedByteArray:
	var points: PackedVector3Array = piece.arrays[Mesh.ARRAY_VERTEX]
	var facing: PackedVector3Array = piece.arrays[Mesh.ARRAY_NORMAL]
	var out := PackedByteArray()
	out.resize(points.size())
	for i: int in points.size():
		if absf(points[i].x) < marks.corner.x * 1.5:
			out[i] = Side.LOWER if _is_low(points[i], facing[i], marks) else Side.UPPER
	return out


static func _is_low(p: Vector3, facing: Vector3, marks: FaceMarks) -> bool:
	var under: float = marks.line(p.x) - p.y
	var near: float = 0.0015 * marks.size
	return under > near or (under > -near and facing.y > 0.0)


## How far the point [param p], whose skin faces [param facing] and that is on [param side], goes at
## the whole of [param move].
func went_by(move: StringName, p: Vector3, facing: Vector3, side: int = Side.ANY) -> Vector3:
	var q := Vector3(absf(p.x), p.y, p.z)
	if side == Side.ANY:
		side = Side.LOWER if _is_low(q, facing, _marks) else Side.UPPER
	var by: Vector3 = _push(move, q, side)
	return Vector3(-by.x if p.x < 0.0 else by.x, by.y, by.z)


func _push(move: StringName, q: Vector3, side: int) -> Vector3:
	match move:
		&"blink":
			return _lids.closed(q) - q
		&"raise", &"knit", &"grieve":
			return _brow(move, q)
	return _speak(move, q, side) if _marks.has_mouth else Vector3.ZERO


func _speak(move: StringName, q: Vector3, side: int) -> Vector3:
	match move:
		&"jaw":
			return _jaw(q, side)
		&"wide":
			return _wide(q)
		&"smile":
			return _smile(q)
	return _frown(q)


## The lower lip, the chin and the floor of the mouth go down round the jaw's joint.
func _jaw(q: Vector3, side: int) -> Vector3:
	var size: float = _marks.size
	var under: float = _marks.line(q.x) - q.y
	var share: float = q.x / _marks.corner.x
	var behind: float = _marks.hinge.y
	var fore: float = smoothstep(behind, behind + 0.06 * size, q.z)
	if side != Side.LOWER and _marks.is_human:
		# The upper lip lifts a little off the teeth.
		var lifts: float = _round(q, _marks.middle + Vector3(0, 0.004, 0), 0.022 * size, 0.2)
		return Vector3(0.0, 0.0022 * size * lifts * maxf(0.0, 1.0 - share * share), 0.0)
	var much: float = smoothstep(0.0, 0.034 * size, under)
	if share < 1.0:
		much = maxf(much, sqrt(1.0 - share * share) * (1.0 - 0.25 * share))
	much *= _marks.throw
	if not _marks.is_human:
		much *= smoothstep(-_marks.crease, _marks.crease, under)
	much *= fore * smoothstep(_marks.chin.y - 0.060 * size, _marks.chin.y - 0.004 * size, q.y)
	if much <= 0.0:
		return Vector3.ZERO
	var arm := Vector2(q.y, q.z) - _marks.hinge
	var turned: Vector2 = arm.rotated(JAW * much) - arm
	# A chin that drops also draws the cheeks in.
	if _marks.crease > 0.0 and share < 1.0:
		# A mouth that does not part deepens instead.
		turned.y -= 0.9 * _marks.crease * maxf(0.0, 1.0 - absf(under) / (2.0 * _marks.crease))
	return Vector3(-0.0018 * size * much * smoothstep(0.5, 1.6, share), turned.x, turned.y)


func _wide(q: Vector3) -> Vector3:
	var size: float = _marks.size
	var here: float = _round(q, _marks.middle - Vector3(0, 0, 0.01), 0.046 * size, 0.35)
	var share: float = minf(1.2, q.x / _marks.corner.x)
	var ahead: float = -0.0045 * size * (1.0 - 0.6 * minf(1.0, share * share))
	return Vector3(0.0075 * size * share, 0.0, ahead) * here


func _smile(q: Vector3) -> Vector3:
	var size: float = _marks.size
	var corner: Vector3 = _marks.corner
	var cheek: Vector3 = corner + Vector3(0.018, 0.032, -0.004) * size
	var out: Vector3 = Vector3(0.0060, 0.0078, -0.0030) * _round(q, corner, 0.029 * size, 0.12)
	out += Vector3(0.0015, 0.0042, 0.0032) * _round(q, cheek, 0.030 * size, 0.1)
	var lower: Vector3 = _marks.eye + Vector3(0.0, -0.022 * size, _marks.ball)
	out += Vector3(0.0, 0.0026, 0.0008) * _round(q, lower, 0.020 * size, 0.2)
	return out * size


func _frown(q: Vector3) -> Vector3:
	var size: float = _marks.size
	var out: Vector3 = Vector3(0.0010, -0.0078, 0.0) * _round(q, _marks.corner, 0.027 * size, 0.12)
	out += Vector3(0.0, 0.0024, 0.0010) * _round(q, _marks.middle, 0.020 * size, 0.2)
	var boss: Vector3 = _marks.middle.lerp(_marks.chin, 0.7)
	out += Vector3(0.0, 0.0022, 0.0020) * _round(q, boss, 0.022 * size, 0.1)
	return out * size


func _brow(move: StringName, q: Vector3) -> Vector3:
	var size: float = _marks.size
	# The lid under the brow stays with the eye.
	var over: float = (q.y - _marks.eye.y) / size
	if over < 0.008:
		return Vector3.ZERO
	var free: float = smoothstep(0.008, 0.019, over)
	var inner := Vector3(0.018, _marks.eye.y / size + 0.024, 0.0) * size
	inner.z = _marks.eye.z + 0.045 * size
	var outer: Vector3 = inner + Vector3(0.034, 0.002, -0.014) * size
	var at_inner: float = _round(q, inner, 0.034 * size, 0.15)
	var at_outer: float = _round(q, outer, 0.034 * size, 0.15)
	var by := Vector3.ZERO
	match move:
		&"raise":
			by = Vector3(0.0, 0.0085, 0.0) * minf(1.0, at_inner + at_outer)
		&"knit":
			by = Vector3(-0.0042, -0.0085, 0.0022) * at_inner + Vector3(0.0, 0.0022, 0.0) * at_outer
		_:
			by = Vector3(-0.0022, 0.0098, 0.0) * at_inner - Vector3(0.0, 0.0042, 0.0) * at_outer
	return by * size * free


## How much [param q] belongs to the place [param at]: 1 within [param hold] of its [param reach],
## 0 past it.
static func _round(q: Vector3, at: Vector3, reach: float, hold: float) -> float:
	var away: float = q.distance_squared_to(at)
	if away >= reach * reach:
		return 0.0
	return 1.0 - smoothstep(hold, 1.0, sqrt(away) / reach)


## The way each point of [param arrays] faces once the points have gone by [param went].
static func _turned(arrays: Array, went: PackedVector3Array) -> PackedVector3Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var facing: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var before := PackedVector3Array()
	before.resize(points.size())
	var after: PackedVector3Array = before.duplicate()
	for t: int in range(0, corners.size(), 3):
		var a: int = corners[t]
		var b: int = corners[t + 1]
		var c: int = corners[t + 2]
		if went[a] == Vector3.ZERO and went[b] == Vector3.ZERO and went[c] == Vector3.ZERO:
			continue
		var side: Vector3 = points[b] - points[a]
		var long: Vector3 = points[c] - points[a]
		var old: Vector3 = long.cross(side)
		var new: Vector3 = (long + went[c] - went[a]).cross(side + went[b] - went[a])
		for i: int in [a, b, c]:
			before[i] += old
			after[i] += new
	var out: PackedVector3Array = facing.duplicate()
	for i: int in points.size():
		if before[i] != Vector3.ZERO:
			var way: float = signf(before[i].dot(facing[i]))
			var change: Vector3 = after[i].normalized() - before[i].normalized()
			out[i] = (facing[i] + change * way).normalized()
	return out
