class_name PersonCollar
extends RefCounted
## Fits a portrait's collar and neck to each other (trial, 2026-12-29): the collar's edge is drawn
## in to the neck all round, the neck is kept inside it whatever the head's shape and the build do,
## and the skin is shaded where it meets the cloth. Measured on the person's own mesh, by the angle
## round the neck, once, when the mesh is built.
## Bible: docs/content/portraits.md ("Uniform variant by field")

const SIDES: int = 24
## The neck is measured between these heights over the collar's line, in metres.
const MEASURED := Vector2(0.03, 0.055)
## How much slimmer than the model's a portrait's neck is.
const SLIM: float = 0.98
## Cloth nearer the neck's middle than this belongs to the collar.
const REACH: float = 0.115
## The collar stands this far off the neck and its fitted edge is this high.
const ROOM: float = 0.005
const EDGE: float = 0.04
## The skin stays this far inside the cloth, and is free again this far over the edge, under the
## chin.
const INSIDE: float = 0.004
const FREE: float = 0.055
## Up to here over the edge the skin keeps still when the arms move.
const HELD: float = 0.06
## Skin this far before the neck's middle is the jaw and is left alone.
const JAW := Vector2(0.05, 0.07)
## Height of the soft shadow over the collar, and how open the air is in it.
const SHADOW: float = 0.032
const SHUT: float = 0.1

var _widest: float = 0.05
var _middle: float = 0.0
var _neck := PackedFloat32Array()
var _rim := PackedFloat32Array()
var _edge := PackedFloat32Array()


## Fits [param cloth] and [param skin] to each other; [param line] is the height of the
## collar and [param widest] the most half the neck's width may be.
static func fit(
	cloth: PersonMesh.Joined, skin: PersonMesh.Joined, line: float, widest: float
) -> void:
	var collar := PersonCollar.new()
	collar._widest = widest
	collar._measure_neck(skin.points, line)
	collar._measure_edge(cloth.points, line)
	collar._draw_in(cloth)
	collar._tuck(skin)


func _measure_neck(points: PackedVector3Array, line: float) -> void:
	var front: float = -INF
	var back: float = INF
	for at: Vector3 in points:
		if absf(at.x) < 0.02 and at.y > line + MEASURED.x and at.y < line + MEASURED.y:
			front = maxf(front, at.z)
			back = minf(back, at.z)
	_middle = (front + back) * 0.5
	_neck.resize(SIDES)
	for at: Vector3 in points:
		if at.y > line + MEASURED.x and at.y < line + MEASURED.y:
			var side: int = roundi(_side(at)) % SIDES
			# The narrowest place: lower down the neck spreads into the shoulders.
			var away: float = minf(_away(at), _widest)
			_neck[side] = away if _neck[side] == 0.0 else minf(_neck[side], away)
	_fill(_neck, _widest * 0.9)


## Where the cloth ends round the neck: its height, and how far from the middle.
func _measure_edge(points: PackedVector3Array, line: float) -> void:
	_rim.resize(SIDES)
	_edge.resize(SIDES)
	for at: Vector3 in points:
		if _away(at) > REACH or at.y < line - EDGE * 2.0:
			continue
		var side: int = roundi(_side(at)) % SIDES
		if _rim[side] == 0.0 or at.y > _rim[side]:
			_rim[side] = at.y
	_fill(_rim, line)
	for side: int in SIDES:
		_edge[side] = _neck[side] * SLIM + ROOM


func _draw_in(cloth: PersonMesh.Joined) -> void:
	for i: int in cloth.points.size():
		var at: Vector3 = cloth.points[i]
		var away: float = _away(at)
		if away > REACH:
			continue
		var side: float = _side(at)
		var rim: float = _read(_rim, side)
		var share: float = smoothstep(rim - EDGE, rim - 0.006, at.y)
		share *= 1.0 - smoothstep(REACH * 0.8, REACH, away)
		cloth.points[i] = _put(at, lerpf(away, _read(_edge, side), share))
		cloth.hold(i, share)


func _tuck(skin: PersonMesh.Joined) -> void:
	for i: int in skin.points.size():
		var at: Vector3 = skin.points[i]
		var side: float = _side(at)
		var over: float = at.y - _read(_rim, side)
		if over <= HELD:
			skin.hold(i, 1.0)
		if over > FREE:
			continue
		var most: float = _read(_edge, side) - INSIDE + maxf(0.0, over) * 0.08
		# Deeper down the clothes lie closer to the body than the collar's edge does.
		most *= lerpf(0.8, 1.0, smoothstep(-0.05, -0.01, over))
		var share: float = 1.0 - smoothstep(FREE * 0.5, FREE, over)
		if over > 0.0:
			share *= 1.0 - smoothstep(JAW.x, JAW.y, at.z - _middle)
		skin.points[i] = _put(at, lerpf(_away(at), minf(_away(at), most), share))
		skin.shut(i, lerpf(SHUT, 1.0, smoothstep(0.0, SHADOW, over)))


func _away(at: Vector3) -> float:
	return Vector2(at.x, at.z - _middle).length()


## The place round the neck, 0 to [constant SIDES].
func _side(at: Vector3) -> float:
	return fposmod(atan2(at.x, at.z - _middle) / TAU, 1.0) * SIDES


func _put(at: Vector3, away: float) -> Vector3:
	var flat: Vector2 = Vector2(at.x, at.z - _middle).normalized() * away
	return Vector3(flat.x, at.y, flat.y + _middle)


func _read(row: PackedFloat32Array, side: float) -> float:
	var low: int = int(side) % SIDES
	return lerpf(row[low], row[(low + 1) % SIDES], side - floorf(side))


## Gives sides without a point the value of the nearest that has one, then evens the row out.
func _fill(row: PackedFloat32Array, otherwise: float) -> void:
	var had: PackedFloat32Array = row.duplicate()
	for side: int in SIDES:
		var step: int = 0
		while row[side] == 0.0 and step <= SIDES:
			step += 1
			row[side] = maxf(had[(side + step) % SIDES], had[posmod(side - step, SIDES)])
		if row[side] == 0.0:
			row[side] = otherwise
	had = row.duplicate()
	for side: int in SIDES:
		var beside: float = had[(side + 1) % SIDES] + had[posmod(side - 1, SIDES)]
		row[side] = had[side] * 0.5 + beside * 0.25
