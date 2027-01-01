class_name FaceMouth
extends RefCounted
## The inside of a person's mouth, which only a live portrait opens: two rows of teeth and a tongue,
## in the hollow that the heads have behind the lips, whose skin turns dark.
## Bible: docs/content/portraits.md ("Moving faces")

const TOOTH := Color(0.62, 0.58, 0.50)
const TONGUE := Color(0.24, 0.07, 0.07)
## Steps along a row of teeth, and how many teeth it is.
const STEPS: int = 36
const TEETH: int = 10
## Half of a row's width beside the mouth's, and how much farther back its ends are, in metres.
const WIDE: float = 0.92
const DEEP: float = 0.022
## Behind the lips, in metres.
const BEHIND: float = 0.0125
## Each row's nearest and farthest edge from the line of the mouth.
const UPPER := Vector2(-0.0028, 0.0125)
const LOWER := Vector2(-0.0046, -0.0125)
## Points round and along the tongue.
const ROUND: int = 10
const LONG: int = 6


## The teeth and the tongue at [param marks], and dark skin inside the mouth of [param skin].
static func make(skin: PersonMesh.Joined, marks: FaceMarks) -> PersonMesh.Joined:
	skin.mark_inside(_is_inside.bind(marks.middle))
	var out := PersonMesh.Joined.new()
	var bone: Joint = Joint.new(skin, _skull_point(skin, marks))
	for row: Vector2 in [UPPER, LOWER]:
		_add(out, _teeth(marks, row), TOOTH, bone)
	_add(out, _tongue(marks), TONGUE, bone)
	return out


## The [enum FaceMoves.Side] of each point of what [method make] gives.
static func sides() -> PackedByteArray:
	var out := PackedByteArray()
	for i: int in (STEPS + 1) * 4 + (LONG + 1) * ROUND:
		out.append(FaceMoves.Side.UPPER if i < (STEPS + 1) * 2 else FaceMoves.Side.LOWER)
	return out


static func _is_inside(point: Vector3, facing: Vector3, middle: Vector3) -> bool:
	var at: Vector3 = point - middle
	# The throat, far behind the face's own skin.
	if absf(at.x) < 0.014 and at.y > -0.027 and at.y < 0.02 and at.z < -0.05:
		return true
	var way: Vector3 = Vector3(0.0, 0.0, -0.032) - at
	var far: float = way.length()
	return far < 0.066 and absf(at.x) < 0.045 and facing.dot(way) > 0.15 * far


static func _add(out: PersonMesh.Joined, shape: Array, ink: Color, bone: Joint) -> void:
	var spots: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
	var inks := PackedColorArray()
	inks.resize(spots.size())
	inks.fill(ink)
	for i: int in spots.size():
		# A tooth is darker where the next one starts.
		if ink == TOOTH:
			var place: float = float(i / 2) / STEPS * TEETH
			inks[i] = ink * (1.0 - 0.45 * pow(absf(cos(place * PI)), 8.0))
			inks[i].a = 1.0
	out.add_plain(shape, inks, bone.skin, bone.point)


## One row: a band along an arc, its near edge at the line of the mouth.
static func _teeth(marks: FaceMarks, row: Vector2) -> Array:
	var spots := PackedVector3Array()
	var facing := PackedVector3Array()
	var corners := PackedInt32Array()
	for step: int in STEPS + 1:
		var across: float = float(step) / STEPS * 2.0 - 1.0
		var x: float = across * marks.corner.x * WIDE
		var z: float = marks.middle.z - BEHIND - DEEP * across * across
		var way := Vector3(across * 0.8, 0.0, 1.0).normalized()
		for height: float in [row.x, row.y]:
			spots.append(Vector3(x, marks.middle.y + height, z))
			facing.append(way)
		if step > 0:
			var at: int = step * 2
			corners.append_array([at - 2, at - 1, at, at, at - 1, at + 1])
	if row.y < row.x:
		corners.reverse()
	return _shape(spots, facing, corners)


static func _tongue(marks: FaceMarks) -> Array:
	var spots := PackedVector3Array()
	var facing := PackedVector3Array()
	var corners := PackedInt32Array()
	var middle: Vector3 = marks.middle - Vector3(0.0, 0.0150, 0.038)
	var size := Vector3(marks.corner.x * 0.72, 0.0075, 0.022)
	for i: int in LONG + 1:
		var fore: float = float(i) / LONG * PI
		for k: int in ROUND:
			var turn: float = float(k) / ROUND * TAU
			var way := Vector3(sin(fore) * cos(turn), sin(fore) * sin(turn), cos(fore))
			spots.append(middle + way * size)
			facing.append((way / size).normalized())
			if i > 0:
				var next: int = (k + 1) % ROUND
				var a: int = (i - 1) * ROUND
				var b: int = i * ROUND
				corners.append_array([a + k, b + k, a + next, a + next, b + k, b + next])
	return _shape(spots, facing, corners)


static func _shape(
	spots: PackedVector3Array, facing: PackedVector3Array, corners: PackedInt32Array
) -> Array:
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = spots
	out[Mesh.ARRAY_NORMAL] = facing
	out[Mesh.ARRAY_INDEX] = corners
	return out


## A point of the skin that goes with the skull alone.
static func _skull_point(skin: PersonMesh.Joined, marks: FaceMarks) -> int:
	var best: int = 0
	for i: int in skin.points.size():
		if (
			skin.points[i].distance_squared_to(marks.middle)
			< skin.points[best].distance_squared_to(marks.middle)
		):
			best = i
	return best


## What the mouth hangs on: the bones of a point of the skin.
class Joint:
	extends RefCounted

	var skin: PersonMesh.Joined = null
	var point: int = 0

	func _init(of: PersonMesh.Joined, at: int) -> void:
		skin = of
		point = at
