class_name PersonEyes
extends RefCounted
## Lays a person's eyelids over their eyeballs. The shapes of a face add up, and
## the sum can push a lid into the ball; no skin may be there. Used once, when the mesh is built.
## Bible: docs/content/portraits.md

## An eyeball's radius in the models, in metres (tools/people/heads.py).
const BALL: float = 0.0297
## Skin this far over the ball is eased onto it.
const RIM: float = 0.0094
## How far over the ball the lids lie, and the lashes before them.
const LID: float = 0.0009
const LASH: float = 0.0019

var _middles: Array[Vector3] = []


## The eyes of the "eyes" piece whose points are [param points].
static func of(points: PackedVector3Array) -> PersonEyes:
	var eyes := PersonEyes.new()
	for side: float in [1.0, -1.0]:
		var low := Vector3(INF, INF, INF)
		var high := -low
		for point: Vector3 in points:
			if point.x * side > 0.0:
				low = low.min(point)
				high = high.max(point)
		eyes._middles.append(Vector3((low.x + high.x) * 0.5, (low.y + high.y) * 0.5, high.z - BALL))
	return eyes


## The middle of the left eyeball.
func left() -> Vector3:
	return _middles[0]


## Moves what is in or close to the balls of [param points], from the index [param start] on, to
## at least [param gap] over them.
func clear(points: PackedVector3Array, start: int, gap: float) -> void:
	var reach: float = BALL + gap
	for middle: Vector3 in _middles:
		for i: int in range(start, points.size()):
			var way: Vector3 = points[i] - middle
			if way.z <= 0.0:
				continue
			var away: float = way.length()
			if away < reach * 0.55 or away > reach + RIM:
				continue
			var over: float = maxf(0.0, away - reach)
			points[i] = middle + way / away * (reach + over * smoothstep(0.0, RIM, over))
