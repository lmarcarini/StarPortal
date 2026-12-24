class_name AlienGarb
extends RefCounted
## Shoulders and clothes for the peoples who are not built like us: a torso under any shoulder
## line, and the pieces their clothes are made of (hanging cloth, strings of beads, rings and
## rims of metal), painted with the torso's light like the staff's uniforms.
## Bible: docs/content/portraits.md ("Other peoples")

const SIZE: int = PortraitCanvas.SIZE


## A torso whose upper edge runs through [param line] (column, row; left to right), after which
## the canvas holds its light. [param depth] is how far the chest stands out.
static func torso(canvas: PortraitCanvas, line: Array[Vector2], depth: float) -> PortraitMask:
	var mask := PortraitMask.new()
	var first: int = SIZE
	for point: Vector2 in line:
		first = mini(first, int(point.y))
	var relief := PortraitRelief.new(Rect2i(0, first - 4, SIZE, SIZE - first + 4))
	var middle: float = (line[0].x + line[line.size() - 1].x) * 0.5
	var half: float = (line[line.size() - 1].x - line[0].x) * 0.5 + 6.0
	for x: int in SIZE:
		var edge: float = _edge(line, x)
		var t: float = clampf((x - middle) / half, -1.0, 1.0)
		for y: int in range(relief.y0, SIZE):
			var under: float = maxf(0.0, y - edge)
			relief.height[(y - relief.y0) * SIZE + x] = (
				depth * sqrt(1.0 - t * t) - (7.0 * exp(-under / 3.5) if under < 16.0 else 0.0)
			)
			if y >= edge:
				mask.set_span(y, x, x)
	canvas.torso = relief
	return mask


## Folds of cloth hanging from ([param from]) to ([param to]), deepest in the middle.
static func fold(canvas: PortraitCanvas, from: Vector2, to: Vector2, depth: float) -> void:
	var steps: int = maxi(2, int(from.distance_to(to) / 1.5))
	for k: int in steps + 1:
		var t: float = k / float(steps)
		var at: Vector2 = from.lerp(to, t)
		var share: float = depth * sin(PI * clampf(t * 0.8 + 0.15, 0.0, 1.0))
		canvas.torso.glow(at, Vector2(1.0, 1.2), -share)
		canvas.torso.glow(at + Vector2(-2.0, -0.6), Vector2(1.1, 1.2), share * 0.55)


## A string from ([param a]) to ([param b]) sagging by [param sag] with a bead of one of
## [param colours] every three pixels.
static func beads(canvas: PortraitCanvas, ends: Rect2, sag: float, colours: Array[String]) -> void:
	var a: Vector2 = ends.position
	var b: Vector2 = ends.end
	var last := Vector2(-9.0, -9.0)
	var count: int = 0
	for k: int in 160:
		var t: float = k / 159.0
		var at: Vector2 = a.lerp(b, t) + Vector2(0.0, sag * 4.0 * t * (1.0 - t))
		if at.distance_to(last) < 3.0:
			continue
		last = at
		bead(canvas, Vector2i(at.round()), PortraitTones.cloth(colours[count % colours.size()]))
		count += 1


## One bead, two pixels wide, lit from the upper left, with its shadow.
static func bead(canvas: PortraitCanvas, at: Vector2i, tones: PackedColorArray) -> void:
	canvas.blend(at.x + 2, at.y + 1, Color.BLACK, 0.35)
	canvas.blend(at.x + 1, at.y + 2, Color.BLACK, 0.45)
	canvas.blend(at.x, at.y + 2, Color.BLACK, 0.35)
	canvas.dot(at.x, at.y, tones[7])
	canvas.dot(at.x + 1, at.y, tones[5])
	canvas.dot(at.x, at.y + 1, tones[4])
	canvas.dot(at.x + 1, at.y + 1, tones[2])


## A round band of metal between [param radii].x and .y about [param at], lit as a rounded rim.
static func ring(
	canvas: PortraitCanvas, at: Vector2, radii: Vector2, tones: PackedColorArray
) -> void:
	var light := Vector2(PortraitRelief.LIGHT.x, PortraitRelief.LIGHT.y)
	for y: int in range(floori(at.y - radii.y), ceili(at.y + radii.y) + 1):
		for x: int in range(floori(at.x - radii.y), ceili(at.x + radii.y) + 1):
			var from: Vector2 = Vector2(x, y) - at
			var reach: float = from.length()
			if reach < radii.x or reach > radii.y:
				continue
			var t: float = (reach - radii.x) / (radii.y - radii.x) * 2.0 - 1.0
			var facing: float = from.normalized().dot(light) * t
			var value: float = 0.46 + facing * 0.5 + 0.18 * (1.0 - t * t)
			canvas.dot(x, y, tones[PortraitTones.step_of(value)])


## Warm light from a flame at [param at] on every pixel of the figure within [param reach].
static func glow(canvas: PortraitCanvas, at: Vector2, reach: float, colour: Color) -> void:
	for y: int in range(maxi(0, floori(at.y - reach)), mini(SIZE - 1, ceili(at.y + reach)) + 1):
		for x: int in range(maxi(0, floori(at.x - reach)), mini(95, ceili(at.x + reach)) + 1):
			if canvas.figure[y * SIZE + x] == 0:
				continue
			var near: float = 1.0 - Vector2(x, y).distance_to(at) / reach
			if near > 0.0:
				# In three flat bands, like every other light here.
				var own: Color = canvas.image.get_pixel(x, y)
				var warm: Color = own * colour * 1.9 + colour * 0.05
				canvas.blend(x, y, Color(warm, 1.0).clamp(), ceilf(near * 3.0) / 3.0 * 0.36)


static func _edge(line: Array[Vector2], x: int) -> float:
	if x < line[0].x or x > line[line.size() - 1].x:
		return SIZE + 1.0
	for i: int in line.size() - 1:
		if x > line[i + 1].x:
			continue
		var before: Vector2 = line[maxi(0, i - 1)]
		var after: Vector2 = line[mini(line.size() - 1, i + 2)]
		var k: float = (x - line[i].x) / (line[i + 1].x - line[i].x)
		return cubic_interpolate(line[i].y, line[i + 1].y, before.y, after.y, k)
	return SIZE + 1.0
