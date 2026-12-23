class_name PortraitFacialHair
extends RefCounted
## Stubble, moustache and beard of a portrait. A beard follows the jaw, leaves the lips clear
## and is painted in short strands; stubble only darkens the skin of the same area, with a
## broken edge.
## Bible: docs/content/portraits.md ("The appearance record")


## Paints the record's "facial_hair" on the head.
static func draw(canvas: PortraitCanvas) -> void:
	match canvas.trait_of("facial_hair"):
		"stubble":
			_draw_stubble(canvas)
		"moustache":
			_draw_moustache(canvas)
		"beard":
			_draw_beard(canvas)
			_draw_moustache(canvas)


## Depth inside the beard area at ([param x], [param y]): below 0 outside, larger inside.
static func _depth(head: PortraitHead, x: int, y: int) -> float:
	var dx: float = absf(x - head.fx) / head.half
	# The beard's upper edge: along the jaw at the sides, under the cheek, up to the lip.
	var edge: float = lerpf(
		head.mouth_y - 3.0, PortraitHead.EYE + 6.0, pow(clampf(dx, 0.0, 1.0), 2.2)
	)
	if dx < 0.42:
		edge = head.nose_y + 2.0
	return y - edge


static func _draw_stubble(canvas: PortraitCanvas) -> void:
	var head: PortraitHead = canvas.head
	for y: int in range(PortraitHead.EYE + 6, head.chin + 1):
		for x: int in range(head.left[y], head.right[y] + 1):
			var depth: float = _depth(head, x, y)
			if depth < 0.0 or (depth < 2.0 and (x + y) % 2 == 0):
				continue
			canvas.blend(x, y, canvas.hair[2], 0.30 if (x + y * 2) % 3 != 0 else 0.20)


static func _draw_beard(canvas: PortraitCanvas) -> void:
	var head: PortraitHead = canvas.head
	for y: int in range(PortraitHead.EYE + 6, head.chin + 3):
		var row: int = mini(y, head.chin)
		for x: int in range(head.left[row], head.right[row] + 1):
			var depth: float = _depth(head, x, y)
			var dx: float = absf(x - head.fx)
			if depth < 0.0 or (depth < 1.0 and canvas.rng.randf() < 0.4):
				continue
			if (
				dx < 5.0
				and y >= head.mouth_y
				and y <= head.mouth_y + 3
				and dx < 6 - y + head.mouth_y
			):
				continue
			if y > head.chin and dx > head.half * 0.36 - (y - head.chin) * 2:
				continue
			var value: float = 0.60 - (x - head.fx) * 0.017 - maxf(0.0, y - head.chin + 6) * 0.03
			value += (canvas.rng.randf() - 0.5) * 0.22
			canvas.dot(x, y, canvas.hair[PortraitTones.step_of(value)])


static func _draw_moustache(canvas: PortraitCanvas) -> void:
	var head: PortraitHead = canvas.head
	for x: int in range(-6, 8):
		var drop: int = 0 if absi(x) < 4 else 1
		var top: int = head.nose_y + 2 + (1 if absi(x) > 2 else 0)
		for y: int in range(top, head.mouth_y + drop):
			var value: float = 0.66 - (y - top) * 0.1 - x * 0.015
			value += (canvas.rng.randf() - 0.5) * 0.16 - (0.14 if x == 0 else 0.0)
			canvas.dot(head.fx + x, y, canvas.hair[PortraitTones.step_of(value)])
