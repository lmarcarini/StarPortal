class_name AlienForm
extends RefCounted
## A rounded shape of a portrait that no human head fits: its outline is given at a few rows
## and drawn smoothly between them, and it is raised as a lit form (PortraitRelief) on which a
## people's painter raises brows, sinks eyes and cuts bark before it is painted in flat bands.
## Bible: docs/content/portraits.md ("Other peoples")

## The surface, for bumps, hollows and light.
var relief: PortraitRelief = null
## First and last row.
var top: int = 0
var bottom: int = 0

var _left := PackedFloat32Array()
var _right := PackedFloat32Array()


## A shape through [param rows], each (row, left column, right column), top to bottom, standing
## out [param depth] pixels. [param ends] is how many rows its top and bottom take to round off.
func _init(rows: Array[Vector3], depth: float, ends: Vector2) -> void:
	top = int(rows[0].x)
	bottom = int(rows[rows.size() - 1].x)
	for y: int in PortraitCanvas.SIZE + 8:
		var edges: Vector2 = _edges(rows, y)
		_left.append(edges.x)
		_right.append(edges.y)
	relief = PortraitRelief.new(Rect2i(0, top - 2, PortraitCanvas.SIZE, bottom - top + 5))
	for row: int in relief.h:
		_raise_row(row, depth, ends)


## Left edge, right edge and middle of row [param y].
func left_at(y: int) -> float:
	return _left[clampi(y, top, bottom)]


func right_at(y: int) -> float:
	return _right[clampi(y, top, bottom)]


func middle_at(y: int) -> float:
	return (left_at(y) + right_at(y)) * 0.5


## Where column [param x] lies across row [param y]: -1 at the left edge, 1 at the right one.
func across(x: float, y: int) -> float:
	return (x - middle_at(y)) / maxf(1.0, (right_at(y) - left_at(y)) * 0.5)


## True when the shape covers ([param x], [param y]).
func has(x: int, y: int) -> bool:
	return y >= top and y <= bottom and x >= ceili(_left[y]) and x <= floori(_right[y])


## Adds [param light] (called with column and row, giving light to add) to the whole surface.
func shade(light: Callable) -> void:
	for y: int in range(top, mini(bottom, PortraitCanvas.SIZE - 1) + 1):
		for x: int in range(maxi(0, ceili(_left[y])), mini(95, floori(_right[y])) + 1):
			var more: float = light.call(x, y)
			relief.offset[(y - relief.y0) * relief.w + x - relief.x0] += more


## Paints the shape; [param tones] is called with column and row and gives the tones there.
func paint(canvas: PortraitCanvas, tones: Callable) -> void:
	for y: int in range(top, mini(bottom, PortraitCanvas.SIZE - 1) + 1):
		for x: int in range(ceili(_left[y]), floori(_right[y]) + 1):
			var here: PackedColorArray = tones.call(x, y)
			canvas.dot(x, y, here[PortraitTones.step_of(relief.light(x, y))])


func _raise_row(row: int, depth: float, ends: Vector2) -> void:
	var y: int = row + relief.y0
	var half: float = (right_at(y) - left_at(y)) * 0.5 + 1.6
	var up: float = clampf((top + ends.x - y) / maxf(ends.x, 1.0), 0.0, 1.0)
	var under: float = clampf((y - bottom + ends.y) / maxf(ends.y, 1.0), 0.0, 1.0)
	var fall: float = up * up * up * 9.0 + under * under * 5.0
	for col: int in relief.w:
		var t: float = absf(col + relief.x0 - middle_at(y) + 0.8) / half
		var rise: float = depth * sqrt(1.0 - t * t * sqrt(t)) if t < 1.0 else 0.0
		relief.height[row * relief.w + col] = rise - fall


## The edges of row [param y], on a smooth curve through the rows given.
static func _edges(rows: Array[Vector3], y: int) -> Vector2:
	var last: int = rows.size() - 1
	for i: int in last:
		if y > rows[i + 1].x:
			continue
		var a: Vector3 = rows[i]
		var b: Vector3 = rows[i + 1]
		var before: Vector3 = rows[maxi(0, i - 1)]
		var after: Vector3 = rows[mini(last, i + 2)]
		var k: float = clampf((y - a.x) / (b.x - a.x), 0.0, 1.0)
		return Vector2(
			cubic_interpolate(a.y, b.y, before.y, after.y, k),
			cubic_interpolate(a.z, b.z, before.z, after.z, k)
		)
	return Vector2(rows[last].y, rows[last].z)
