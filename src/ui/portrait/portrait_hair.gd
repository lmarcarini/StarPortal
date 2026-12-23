class_name PortraitHair
extends RefCounted
## The hair of a portrait: the back layer behind the neck, and the front layer over the
## skull. The front is a lit dome a little larger than the skull (PortraitHairStyle says how
## much), parted into locks that fall away from the parting along the dome, with a band of
## shine across them, a loose outline, and a shadow on the forehead. Curly hair is built
## from small lit balls instead.
## Bible: docs/content/portraits.md ("The appearance record")

const EYE: int = PortraitHead.EYE
const SIZE: int = PortraitCanvas.SIZE
const ROUND: float = PortraitHead.ROUND
const NOISE: int = 97

var _canvas: PortraitCanvas = null
var _head: PortraitHead = null
var _style: PortraitHairStyle = null
var _name: String = ""
var _noise := PackedFloat32Array()
var _covered := PackedByteArray()
## Per column: the hairline's row, and the column's share of the dome's outline.
var _line := PackedFloat32Array()
var _across := PackedFloat32Array()


func _init(canvas: PortraitCanvas) -> void:
	_canvas = canvas
	_head = canvas.head
	_name = canvas.trait_of("hair")
	_style = PortraitHairStyle.of(_name, canvas.female)
	for i: int in NOISE:
		_noise.append(canvas.rng.randf())
	_covered.resize(SIZE * SIZE)
	for x: int in SIZE:
		_line.append(_hairline(x))
		var dx: float = absf(x - _head.CX - 0.5) / (_head.half + _style.side)
		_across.append(pow(dx, ROUND))


## Paints the hair behind the head and shoulders.
func draw_back() -> void:
	match _name:
		"long":
			_draw_curtain()
		"ponytail":
			_draw_tail()
		"bun":
			_ball(Vector2(_head.CX + 4, PortraitHead.TOP - 4), 7.5, 0.0)
		"curly":
			if _canvas.female:
				_draw_curls(Rect2i(24, 21, 48, 45), true)


## Paints the hair over the skull.
func draw_front() -> void:
	if _name == "bald":
		return
	if _name == "curly":
		_draw_curls(Rect2i(24, 6, 48, 42), false)
		return
	for y: int in range(4, maxi(_style.burn, _style.fall) + 1):
		var up: float = maxf(0.0, (EYE - y) / (EYE - PortraitHead.TOP + _style.top))
		var high: float = pow(up, ROUND)
		for x: int in range(18, 79):
			if _covers(x, y, high):
				_covered[y * SIZE + x] = 1
				_paint_strand(x, y)
	_shade_edges()


## True when the front layer covers ([param x], [param y]); [param high] is the row's share of
## the dome's outline.
func _covers(x: int, y: int, high: float) -> bool:
	if y > EYE:
		return _covers_side(x, y, absf(x - _head.CX - 0.5) - _head.half - _style.side)
	if y >= _line[x]:
		return false
	var form: float = _across[x] + high
	if form < 0.7 or form > 1.7:
		return form < 1.0
	var angle: float = atan2(EYE - y, x - _head.CX - 0.5)
	return form <= 1.0 + ROUND * (_wave(angle * 7.0) - 0.45) * _style.loose / 20.0


## Below the eyes: sideburns, or hair falling beside the face.
func _covers_side(x: int, y: int, past: float) -> bool:
	if _style.fall == 0:
		var near: bool = x > _head.fx
		var edge: int = _head.right[y] if near else _head.left[y]
		return near and y <= _style.burn and absi(x - edge) <= 1 and not _canvas.female
	var t: float = (y - EYE) / float(_style.fall - EYE)
	var tip: float = _style.fall - _wave(x * 0.55) * 12.0
	if y > tip or past > 2.6 * sin(t * PI * 0.8) + _wave(y * 0.12) * 1.2 * minf(1.0, t * 6.0):
		return false
	var row: int = mini(y, _head.chin - 6)
	var inside: float = 1.5 + _wave(y * 0.15 + 9.0) * 1.5 - maxf(0.0, y - _head.chin + 6) * 0.12
	return x < _head.left[row] + inside or x > _head.right[row] - inside


## Row the hair ends over the face at column [param x].
func _hairline(x: int) -> float:
	var dx: float = x - _head.fx
	var u: float = dx / _head.half
	# The near temple (right) shows more hair than the far one.
	var temple: float = 0.78 if u > 0.0 else 0.82
	if absf(u) > temple:
		# Slants down to the ear; men's sideburns go on from there.
		var share: float = clampf((absf(u) - temple) / (1.0 - temple), 0.0, 1.0)
		return EYE - 5.0 + 6.0 * share if _style.fall == 0 else EYE + 1.0
	var row: float = _style.line + pow(absf(u) / temple, 4.0) * 5.0
	if _name == "receding":
		row = _style.line - 3.2 * exp(-pow((absf(u) - 0.52) / 0.2, 2.0))
	var away: float = dx - _style.part
	row += _style.sweep * clampf(absf(away) / _head.half, 0.0, 1.0) * (1.0 if away < 0.0 else 0.6)
	return row + (_wave(_flow(x, int(row)) * _style.count * 0.6) - 0.5) * (_style.loose + 0.6) * 1.8


## Which lock ([param x], [param y]) belongs to: the same number all along a lock. Locks
## leave the parting and curve down over the dome.
func _flow(x: float, y: float) -> float:
	var top: float = PortraitHead.TOP - _style.top
	var down: float = clampf((y - top + 2.0) / (EYE - top), 0.05, 1.0)
	var spread: float = sqrt(1.0 - pow(1.0 - down, 2.0))
	return (x - _head.fx - _style.part) / (_head.half * 1.6 * spread)


func _paint_strand(x: int, y: int) -> void:
	var wide: float = _head.half + _style.side
	var nx: float = (
		clampf((x - _head.CX) / wide, -1.0, 1.0)
		* lerpf(0.92, 0.6, clampf((y - EYE + 8) / 20.0, 0.0, 1.0) if _style.fall > 0 else 0.0)
	)
	var high: float = (EYE - y) / (EYE - PortraitHead.TOP + _style.top)
	var ny: float = -clampf(high, -0.1, 1.0) * 0.85
	var nz: float = sqrt(maxf(0.04, 1.0 - nx * nx - ny * ny))
	var light: Vector3 = PortraitRelief.LIGHT
	var facing: float = maxf(0.0, nx * light.x + ny * light.y + nz * light.z)
	var value: float = 0.14 + 0.56 * facing
	var flow: float = _flow(x, y)
	if _style.faded:
		flow = x * 0.09 + floorf(y / 3.0) * 0.37
	value += (_wave(flow * _style.count) - 0.5) * _style.strand
	value += (_wave(flow * _style.count * 0.37 + 31.0) - 0.5) * _style.strand * 0.9
	var shine: float = (high - 0.62 + nx * 0.22) / 0.13
	value += exp(-shine * shine) * 0.24 * _wave(flow * _style.count * 0.8 + 5.0)
	if y > EYE and _style.fall > 0:
		value -= 0.03 * (y - EYE) / float(_style.fall - EYE)
	var colour: Color = _canvas.hair[PortraitTones.step_of(value)]
	if _style.faded:
		colour = colour.lerp(_canvas.skin[3], _fade(x, y))
	_canvas.dot(x, y, colour)


## How much skin shows through clipped hair at ([param x], [param y]).
func _fade(x: int, y: int) -> float:
	var base: float = 0.30 if _name == "buzz" else 0.0
	var side: float = absf(x - _head.fx) / _head.half
	if side > 0.74 and y > PortraitHead.TOP + 8:
		base += 0.18 + clampf((y - PortraitHead.TOP - 8) / 40.0, 0.0, 0.4)
	return base


## A dark lower edge where the hair ends over the face, and its shadow on the skin.
func _shade_edges() -> void:
	for y: int in range(4, SIZE - 1):
		for x: int in range(18, 79):
			if _covered[y * SIZE + x] == 0 or _covered[(y + 1) * SIZE + x] == 1:
				continue
			if not _head.has(x, y + 1):
				continue
			if not _style.faded:
				_canvas.blend(x, y, _canvas.hair[1], 0.45)
			_canvas.blend(x, y + 1, _canvas.skin[1], 0.18 if _style.faded else 0.42)
			if y < EYE - 6 and not _style.faded:
				_canvas.blend(x, y + 2, _canvas.skin[1], 0.18)


## Long hair behind the neck, in shade.
func _draw_curtain() -> void:
	for y: int in range(EYE - 6, 90):
		var wide: float = _head.half + 1.0 + 3.5 * smoothstep(EYE - 6, 70, y)
		for x: int in range(int(_head.CX - wide), int(_head.CX + wide) + 1):
			if y > 88 - _wave(x * 0.5) * 9.0:
				continue
			var value: float = 0.24 - (x - _head.CX) * 0.004 + (_wave(x * 0.7) - 0.5) * 0.18
			_canvas.dot(x, y, _canvas.hair[PortraitTones.step_of(value)])


## A ponytail falling behind the near shoulder.
func _draw_tail() -> void:
	for y: int in range(22, 82):
		var t: float = (y - 22) / 60.0
		var middle: float = _head.CX + _head.half + 0.5 + sin(t * PI) * 5.0
		var wide: float = 5.2 * pow(sin(clampf(t * 0.9 + 0.1, 0.0, 1.0) * PI), 0.6)
		for x: int in range(ceili(middle - wide), floori(middle + wide) + 1):
			var across: float = (x - middle) / maxf(wide, 1.0)
			var value: float = 0.52 - across * 0.26 + (_wave(across * 4.0 + 3.0) - 0.5) * 0.4
			_canvas.dot(x, y, _canvas.hair[PortraitTones.step_of(value)])


## Curls over [param area]: small lit balls, from the outside in. Behind the head
## ([param behind]) they are in shade.
func _draw_curls(area: Rect2i, behind: bool) -> void:
	for gy: int in range(area.position.y, area.end.y, 3):
		for gx: int in range(area.position.x - 4, area.end.x + 5, 4):
			var at := Vector2(
				gx + _canvas.rng.randf_range(-1.4, 1.4) + (2.0 if gy % 8 == 0 else 0.0),
				gy + _canvas.rng.randf_range(-1.2, 1.2)
			)
			if behind or _curl_fits(at):
				if behind and _past_volume(at):
					continue
				_ball(at, _canvas.rng.randf_range(2.8, 3.9), -0.2 if behind else 0.0)
	if not behind:
		_shade_edges()


## True when a curl behind the head at [param at] would stand off too far: the volume grows
## from the crown down to the ears.
func _past_volume(at: Vector2) -> bool:
	var reach: float = lerpf(-4.0, 5.0, smoothstep(18.0, 36.0, at.y)) + _wave(at.y)
	return absf(at.x - _head.CX) > _head.half + reach


func _curl_fits(at: Vector2) -> bool:
	var dx: float = absf(at.x - _head.CX)
	var wide: float = _head.half + _style.side - 1.5
	if at.y > EYE:
		if not _canvas.female and at.x < _head.CX:
			return false
		return dx > _head.half - 0.5 and dx < wide + 1.0 and at.y < _style.burn
	var high: float = (EYE - at.y) / (EYE - PortraitHead.TOP + _style.top - 2.0)
	if pow(dx / wide, 2.0) + pow(high, 2.0) > 1.0:
		return false
	return at.y < _line[clampi(int(at.x), 0, SIZE - 1)] - 2.5


## A lit ball of hair at [param at], lightened by [param lift].
func _ball(at: Vector2, radius: float, lift: float) -> void:
	var dome := Vector2((at.x - _head.CX) / (_head.half + 6.0), (at.y - EYE + 8.0) / 30.0)
	var base: float = 0.44 - dome.x * 0.16 - dome.y * 0.16 + lift
	for y: int in range(floori(at.y - radius), ceili(at.y + radius) + 1):
		for x: int in range(floori(at.x - radius), ceili(at.x + radius) + 1):
			var from: Vector2 = (Vector2(x, y) - at) / radius
			var r2: float = from.length_squared()
			if r2 > 1.0:
				continue
			var value: float = base - (from.x + from.y) * 0.17
			value -= 0.12 if r2 > 0.62 and from.x + from.y > 0.0 else 0.0
			value += (_wave(sqrt(r2) * 6.0 + at.x) - 0.5) * 0.12
			_canvas.dot(x, y, _canvas.hair[PortraitTones.step_of(value)])
			_covered[clampi(y, 0, SIZE - 1) * SIZE + clampi(x, 0, SIZE - 1)] = 1


## Smooth noise from 0 to 1 along [param at].
func _wave(at: float) -> float:
	var whole: int = floori(at)
	var share: float = at - whole
	share = share * share * (3.0 - 2.0 * share)
	return lerpf(_noise[posmod(whole, NOISE)], _noise[posmod(whole + 1, NOISE)], share)
