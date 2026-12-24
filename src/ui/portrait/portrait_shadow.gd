class_name PortraitShadow
extends RefCounted
## Puts a cut-out portrait against the light: the features sink into near-black and a thin cool
## light runs along the outline, so somebody is clearly there and nobody can say who.
## Bible: docs/content/portraits.md ("Places behind a caller")

## The shadow, and how much of the portrait's own light is left in it.
const DARK := Color8(9, 12, 18)
const LEFT: float = 0.16
## The light along the outline, its strength on each side, and how many pixels deep it goes.
const EDGE := Color8(122, 148, 180)
const BRIGHT_SIDE: float = 0.75
const DIM_SIDE: float = 0.22
const DEPTH: int = 2


## Darkens [param figure] (RGBA, transparent round the portrait) in place.
static func apply(figure: Image) -> void:
	var outline: Image = figure.duplicate()
	for y: int in figure.get_height():
		for x: int in figure.get_width():
			var own: Color = outline.get_pixel(x, y)
			if own.a == 0.0:
				continue
			var light: float = own.get_luminance() * LEFT
			var shade: Color = DARK + Color(light * 0.8, light * 0.9, light, 0.0)
			var edge: float = _edge(outline, x, y)
			figure.set_pixel(x, y, Color(shade.lerp(EDGE, edge), 1.0))


## Strength of the outline's light at ([param x], [param y]): strongest on the right and on top.
static func _edge(outline: Image, x: int, y: int) -> float:
	for step: int in range(1, DEPTH + 1):
		var fade: float = 1.0 / step
		if _is_open(outline, x + step, y) or _is_open(outline, x, y - step):
			return BRIGHT_SIDE * fade
		if _is_open(outline, x - step, y):
			return DIM_SIDE * fade
	return 0.0


## True for a pixel of the picture that is not the figure.
static func _is_open(outline: Image, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= outline.get_width() or y >= outline.get_height():
		return false
	return outline.get_pixel(x, y).a == 0.0
