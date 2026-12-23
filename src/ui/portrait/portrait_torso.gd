class_name PortraitTorso
extends RefCounted
## The neck and torso of a portrait. The torso is a form in relief: rounded shoulders that
## slope from the neck, a chest that turns away at the sides, the crease of each arm and a
## few folds. The garments (PortraitOutfitKit) are painted with its light. Shoulders follow
## the record's "sex" and "build".
## Bible: docs/content/portraits.md ("Uniform variant by field")

const CX: int = PortraitCanvas.CX
const SIZE: int = PortraitCanvas.SIZE
## Row where the garment meets the neck.
const NECK_Y: int = 70
## First row of the neck, hidden behind the jaw.
const NECK_TOP: int = PortraitHead.EYE + 14


## Paints the neck, with the jaw's shadow on it.
static func draw_neck(canvas: PortraitCanvas) -> void:
	var head: PortraitHead = canvas.head
	var half: float = 8.0 if canvas.female else 10.5
	var middle: float = CX + 0.5
	for y: int in range(NECK_TOP, SIZE - 8):
		var flare: float = pow(clampf((y - 66) / 10.0, 0.0, 1.0), 2.0) * 4.0
		for x: int in range(ceili(middle - half - flare), floori(middle + half + flare) + 1):
			var t: float = (x - middle) / (half + flare)
			var value: float = 0.60 - t * 0.22 - pow(absf(t), 3.0) * 0.12
			# The tendons that run down to the collarbones.
			value -= 0.07 if absf(absf(t) - 0.38 + (y - 64) * 0.02) < 0.07 else 0.0
			var shadow: float = head.chin + 3.5 - absf(x - head.fx) * 0.25
			value -= 0.24 if y < shadow else 0.0
			canvas.dot(x, y, canvas.skin[PortraitTones.step_of(value)])


## The torso's outline, after which the canvas holds its light ([member PortraitCanvas.torso]).
static func build(canvas: PortraitCanvas) -> PortraitMask:
	var half: float = 38.0 if canvas.female else 43.0
	half += {"slim": -2.0, "broad": 4.0}.get(canvas.trait_of("build"), 0.0)
	var mask := PortraitMask.new()
	var relief := PortraitRelief.new(Rect2i(0, NECK_Y - 4, SIZE, SIZE - NECK_Y + 4))
	for x: int in SIZE:
		var line: float = _shoulder_line(absf(x - CX - 0.5), half)
		var t: float = clampf((x - CX) / (half + 8.0), -1.0, 1.0)
		var round_off: float = 15.0 * sqrt(1.0 - t * t)
		var bit: int = 1 << (x % PortraitMask.WORD)
		for y: int in range(relief.y0, SIZE):
			var under: float = maxf(0.0, y - line)
			relief.height[(y - relief.y0) * SIZE + x] = (
				round_off - (6.0 * exp(-under / 3.0) if under < 14.0 else 0.0)
			)
			if y >= line:
				mask.rows[y * 2 + x / PortraitMask.WORD] |= bit
	_add_folds(canvas, relief, half)
	relief.bake()
	canvas.torso = relief
	canvas.shoulder = int(half)
	return mask


## Row where the shoulder starts [param dx] columns from the middle.
static func _shoulder_line(dx: float, half: float) -> float:
	if dx > half:
		return SIZE + 1.0
	var neck: float = 10.0
	if dx < neck:
		return NECK_Y
	var slope: float = (dx - neck) / (half - neck)
	var line: float = NECK_Y + 7.0 * pow(slope, 0.8)
	var turn: float = maxf(0.0, slope - 0.62) / 0.38
	return line + 15.0 * (1.0 - sqrt(maxf(0.0, 1.0 - turn * turn)))


static func _add_folds(canvas: PortraitCanvas, relief: PortraitRelief, half: float) -> void:
	for s: int in [-1, 1]:
		var arm: float = CX + s * half * 0.68
		for k: int in 6:
			var at := Vector2(arm + s * k * 0.35, SIZE - 1 - k * 1.7)
			relief.glow(at, Vector2(0.9, 1.4), -0.16)
			relief.glow(at + Vector2(-1.8, 0.0), Vector2(0.9, 1.4), 0.06)
		var from := Vector2(arm - s * 2.0, 88.0 + canvas.rng.randf_range(-1.0, 1.5))
		var slant: float = canvas.rng.randf_range(0.25, 0.6)
		for k: int in 5:
			var at: Vector2 = from + Vector2(-s * k * 1.6, k * slant)
			relief.glow(at, Vector2(1.3, 0.8), -0.10)
			relief.glow(at + Vector2(0.0, -1.6), Vector2(1.3, 0.8), 0.06)
	if canvas.female:
		for s: int in [-1, 1]:
			relief.bump(Vector2(CX + s * 13, 95), Vector2(8.0, 5.0), 3.0)
