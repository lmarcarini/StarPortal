class_name PortraitRelief
extends RefCounted
## A patch of surface in relief: a height for every pixel of a box, built from a base form
## and soft bumps and hollows, then lit from the upper left. The light is a value from 0 to 1
## that PortraitTones turns into flat bands of colour. This is what gives the portraits their
## volume: brow, sockets, nose, cheeks, lips and chin are raised or sunk, not drawn as lines.
## Bible: docs/content/portraits.md ("Style": light from the upper left)

## Direction to the light (x right, y down, z toward the viewer), about unit length.
const LIGHT := Vector3(-0.50, -0.52, 0.69)
const AMBIENT: float = 0.10
const DIFFUSE: float = 0.72
## Bumps reach this many times their spread.
const REACH: float = 2.6

## Top-left corner and size of the patch on the canvas.
var x0: int = 0
var y0: int = 0
var w: int = 0
var h: int = 0
## Height of every pixel, row by row.
var height := PackedFloat32Array()
## Light added to (or taken from) every pixel, on top of the relief.
var offset := PackedFloat32Array()
## The light of every pixel once bake() has run.
var baked := PackedFloat32Array()


func _init(box: Rect2i) -> void:
	x0 = box.position.x
	y0 = box.position.y
	w = box.size.x
	h = box.size.y
	height.resize(w * h)
	offset.resize(w * h)


## Raises (or sinks, when [param amount] is negative) a soft bump centred on [param at] with
## spread [param spread], in canvas pixels.
func bump(at: Vector2, spread: Vector2, amount: float) -> void:
	_add(height, at, spread, amount)


## Lightens (or darkens) softly round [param at].
func glow(at: Vector2, spread: Vector2, amount: float) -> void:
	_add(offset, at, spread, amount)


## Works out the light of the whole patch once, for surfaces painted many times over.
func bake() -> void:
	baked.resize(w * h)
	for y: int in h:
		for x: int in w:
			baked[y * w + x] = light(x + x0, y + y0)


## The light on ([param x], [param y]), 0..1.
func light(x: int, y: int) -> float:
	var cx: int = clampi(x - x0, 1, w - 2)
	var cy: int = clampi(y - y0, 1, h - 2)
	var i: int = cy * w + cx
	var dx: float = (height[i + 1] - height[i - 1]) * 0.5
	var dy: float = (height[i + w] - height[i - w]) * 0.5
	var facing: float = (LIGHT.z - dx * LIGHT.x - dy * LIGHT.y) / sqrt(1.0 + dx * dx + dy * dy)
	var value: float = AMBIENT + DIFFUSE * maxf(facing, 0.0)
	if facing > 0.93:
		value += (facing - 0.93) * 2.2
	return value + offset[i]


func _add(into: PackedFloat32Array, at: Vector2, spread: Vector2, amount: float) -> void:
	var from_x: int = maxi(0, floori(at.x - spread.x * REACH) - x0)
	var to_x: int = mini(w - 1, ceili(at.x + spread.x * REACH) - x0)
	var across := PackedFloat32Array()
	for x: int in range(from_x, to_x + 1):
		var u: float = (x + x0 - at.x) / spread.x
		across.append(exp(-0.5 * u * u) * amount)
	var from_y: int = maxi(0, floori(at.y - spread.y * REACH) - y0)
	var to_y: int = mini(h - 1, ceili(at.y + spread.y * REACH) - y0)
	for y: int in range(from_y, to_y + 1):
		var v: float = (y + y0 - at.y) / spread.y
		var down: float = exp(-0.5 * v * v)
		var row: int = y * w + from_x
		for k: int in across.size():
			into[row + k] += across[k] * down
