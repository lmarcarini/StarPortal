class_name BodyUniform
extends RefCounted
## The details of the uniform on the full-body sprite, in the field's accent colour: collar,
## tie, zipper, lapels, pockets, straps, vest panels, coat opening, epaulettes, belt buckle,
## badge and sleeve patch, and the folds of the cloth. Drawn in pixels over the torso
## (BodyParts).
## Bible: docs/content/portraits.md ("Uniform variant by field")

const CX: int = BodyPainter.CX
const BRASS := "#c9a35a"
const SHIRT := "#d9d4c8"
const BLOUSE := "#a9bccb"
const DARK_TIE := "#262a22"
const RED_TIE := "#7a2e24"
const TUBE := Color8(40, 44, 50)
const SUITS: Array[String] = ["officer", "command", "suit", "blazer"]
const ZIPS: Array[String] = ["standard", "expedition", "coverall", "fatigues", "jacket"]
const STRAPPED: Array[String] = ["expedition", "overalls"]


## Draws the details of [param c]'s uniform for its direction.
static func draw(c: BodyPainter) -> void:
	var tones: PackedColorArray = BodyParts.top_tones(c)
	var variant: String = c.trait_of("variant")
	if variant == "vest":
		_vest(c)
	match c.direction:
		"back":
			_back(c, tones)
		"side":
			_side_collar(c, tones)
		_:
			_folds(c, tones)
			_front(c, variant, tones)


## The field's patch, on the sleeve that faces the light (the near one from the side).
static func sleeve_patch(c: BodyPainter) -> void:
	if c.direction == "back" or not c.trait_of("variant") in ZIPS:
		return
	var tones: PackedColorArray = PortraitTones.cloth(_accent(c))
	var x: float = CX - 2.5 if c.direction == "side" else CX - c.shoulder - 0.5
	var y: int = BodyParts.shoulder_y(c) + 8
	c.shaded(BodyShape.rect(x, y, x + 2.5, y + 3), tones)
	var left: int = BodyShape.pixel(x)
	var row: int = BodyShape.pixel(y) + 3
	c.hline(left + 2, left + 4, row, tones[PortraitTones.HIGHLIGHT])


static func _accent(c: BodyPainter) -> String:
	return PortraitRamp.ACCENTS.get(c.trait_of("field"), BRASS)


## Row of pixels where the shoulders start, and the row just above the belt.
static func _rows(c: BodyPainter) -> Vector2i:
	return Vector2i(
		BodyShape.pixel(BodyParts.shoulder_y(c)), BodyShape.pixel(BodyParts.waist_y(c)) - 6
	)


## Creases from the armpits toward the chest and above the belt.
static func _folds(c: BodyPainter, tones: PackedColorArray) -> void:
	var rows: Vector2i = _rows(c)
	var dark: Color = tones[PortraitTones.OUTLINE]
	for s: int in [-1, 1]:
		var pit: int = c.shoulder * 2 - 7
		for k: int in 8:
			c.tint(BodyPainter.column(s, pit - k), rows.x + 20 + k / 3, dark, 0.32 - k * 0.03)
		for k: int in 6:
			c.tint(BodyPainter.column(s, pit - 5 - k), rows.y - 6 + k / 2, dark, 0.30)
			c.tint(BodyPainter.column(s, pit - 3 - k), rows.y - 13 + k / 2, dark, 0.18)


static func _back(c: BodyPainter, tones: PackedColorArray) -> void:
	var rows: Vector2i = _rows(c)
	var dark: Color = tones[PortraitTones.OUTLINE]
	c.hline(BodyPainter.MIDDLE - 9, BodyPainter.MIDDLE + 8, rows.x - 1, dark)
	c.hline(BodyPainter.MIDDLE - 8, BodyPainter.MIDDLE + 7, rows.x, tones[PortraitTones.LIGHT])
	# The hollow of the spine and the lower edges of the shoulder blades.
	for y: int in range(rows.x + 6, rows.y):
		c.tint(BodyPainter.MIDDLE, y, dark, 0.22)
	for s: int in [-1, 1]:
		for k: int in 9:
			c.tint(BodyPainter.column(s, 6 + k), rows.x + 25 - k / 3, dark, 0.24)
	if c.trait_of("variant") in STRAPPED:
		_straps(c, tones)
	if BodyParts.has_coat(c):
		c.vline(
			BodyPainter.MIDDLE,
			BodyShape.pixel(BodyParts.waist_y(c)),
			BodyShape.pixel(BodyParts.coat_hem(c)),
			tones[PortraitTones.SHADOW]
		)


static func _side_collar(c: BodyPainter, tones: PackedColorArray) -> void:
	var top: int = _rows(c).x
	var x: int = BodyPainter.MIDDLE
	for k: int in 3:
		c.hline(x - 7 + k, x + 8 + k, top - 2 + k, tones[PortraitTones.LIGHT - k])
	c.hline(x - 5, x + 10, top + 1, tones[PortraitTones.OUTLINE])


static func _front(c: BodyPainter, variant: String, tones: PackedColorArray) -> void:
	var rows: Vector2i = _rows(c)
	if BodyParts.has_coat(c):
		var under: String = "#3f6e6a" if c.trait_of("field") == "medicine" else "#2b3340"
		_opening(c, 20.0, PortraitTones.cloth(under))
		_lapels(c, 38, tones)
		var hem: int = BodyShape.pixel(BodyParts.coat_hem(c))
		c.vline(BodyPainter.MIDDLE, rows.x + 38, hem, tones[PortraitTones.SHADOW - 1])
		_pockets(c, rows.y + 10, tones)
	elif variant in SUITS:
		_opening(c, 13.0, PortraitTones.cloth(SHIRT, 0.5))
		var office: bool = c.trait_of("field") == "office"
		_tie(c, 26, PortraitRamp.ACCENTS["office"] if office else DARK_TIE)
		_lapels(c, 26, tones)
		c.vline(BodyPainter.MIDDLE, rows.x + 27, rows.y, tones[PortraitTones.OUTLINE])
		for k: int in 2:
			c.dot(BodyPainter.MIDDLE + 2, rows.x + 31 + k * 8, tones[PortraitTones.HIGHLIGHT])
	elif variant == "shirt_tie":
		_tie(
			c, 40, PortraitRamp.ACCENTS["science"] if c.trait_of("field") == "science" else RED_TIE
		)
		_collar(c, tones)
	elif variant == "scrubs" or variant == "sweater":
		_opening(c, 7.0, c.skin if variant == "scrubs" else PortraitTones.cloth(SHIRT, 0.5))
		_neckline(c, 14, tones)
	elif variant in ZIPS:
		_opening(c, 3.0, c.skin)
		c.vline(BodyPainter.MIDDLE, rows.x + 6, rows.y, tones[PortraitTones.OUTLINE])
		c.vline(BodyPainter.MIDDLE - 1, rows.x + 6, rows.y, tones[PortraitTones.LIGHT])
		_collar(c, tones)
		_pockets(c, rows.x + 17, tones)
	else:
		_crew_neck(c, tones)
	_extras(c, variant, tones)


## Straps, epaulettes, stethoscope, badge and belt buckle.
static func _extras(c: BodyPainter, variant: String, tones: PackedColorArray) -> void:
	var rows: Vector2i = _rows(c)
	if variant in STRAPPED:
		_straps(c, tones)
	if variant == "officer" or variant == "command":
		var gold: PackedColorArray = PortraitTones.cloth(BRASS)
		for s: int in [-1, 1]:
			var out: int = c.shoulder * 2 - 4
			var from: int = BodyPainter.column(s, out - 6)
			c.hline(from, BodyPainter.column(s, out), rows.x + 4, gold[PortraitTones.LIGHT])
			c.hline(from, BodyPainter.column(s, out), rows.x + 5, gold[PortraitTones.SHADOW])
	if variant == "scrubs":
		for s: int in [-1, 1]:
			for k: int in 16:
				c.dot(BodyPainter.column(s, 9 + k / 5), rows.x + k, TUBE)
	if c.trait_of("field") in ["science", "medicine"] and variant != "fatigues":
		_badge(c)
	if not BodyParts.has_coat(c):
		var brass: PackedColorArray = PortraitTones.cloth(BRASS)
		var x: int = BodyPainter.MIDDLE
		c.fill(
			BodyShape.rect(CX - 1, BodyParts.waist_y(c) - 2, CX + 1, BodyParts.waist_y(c) - 0.5),
			brass[PortraitTones.SHADOW]
		)
		c.hline(x - 3, x + 1, rows.y + 2, brass[PortraitTones.HIGHLIGHT])


## A V of [param tones] under the chin, [param deep] units long.
static func _opening(c: BodyPainter, deep: float, tones: PackedColorArray) -> void:
	var y: float = BodyParts.shoulder_y(c) - 1.6
	var x: float = CX + 0.5
	var wide: float = 4.0 + minf(deep, 13.0) * 0.08
	var points := PackedVector2Array(
		[Vector2(x - wide, y), Vector2(x + wide, y), Vector2(x, y + deep)]
	)
	c.shaded(BodyShape.poly(points), tones)


## Turned-back lapels along a V [param deep] pixels long, with a notch.
static func _lapels(c: BodyPainter, deep: int, tones: PackedColorArray) -> void:
	var top: int = _rows(c).x
	for k: int in deep:
		var inner: int = maxi(1, roundi((1.0 - k / float(deep)) * 9.0) + 1)
		var wide: int = 5 if k < deep * 0.4 else maxi(1, roundi((1.0 - k / float(deep)) * 9.0))
		if absi(k - int(deep * 0.4)) <= 1:
			wide = 3
		for s: int in [-1, 1]:
			var near: int = BodyPainter.column(s, inner)
			var far: int = BodyPainter.column(s, inner + wide)
			c.hline(near, far, top + k, tones[PortraitTones.LIGHT if s < 0 else PortraitTones.MID])
			c.dot(far, top + k, tones[PortraitTones.OUTLINE])


## A shirt collar: two points beside the knot.
static func _collar(c: BodyPainter, tones: PackedColorArray) -> void:
	var top: int = _rows(c).x - 3
	for s: int in [-1, 1]:
		for k: int in 9:
			var near: int = BodyPainter.column(s, 3 + (absi(k - 5) if k < 5 else 0))
			var far: int = BodyPainter.column(s, 9 - maxi(0, k - 5) * 2)
			var tone: int = PortraitTones.HIGHLIGHT if s < 0 else PortraitTones.LIGHT
			c.hline(near, far, top + k, tones[tone])
			c.dot(far, top + k + 1, tones[PortraitTones.SHADOW - 1])


static func _tie(c: BodyPainter, deep: int, hex: String) -> void:
	var tones: PackedColorArray = PortraitTones.cloth(hex)
	var top: int = _rows(c).x
	for k: int in deep:
		var half: int = 3 if k < 4 else 2 + int(k > deep * 0.4)
		if k > deep - 3:
			half = maxi(1, deep - k)
		for x: int in range(-half, half):
			var tone: int = PortraitTones.LIGHT if x < 0 else PortraitTones.SHADOW
			c.dot(BodyPainter.MIDDLE + x, top + k, tones[tone])
	c.hline(BodyPainter.MIDDLE - 2, BodyPainter.MIDDLE + 1, top + 4, tones[PortraitTones.OUTLINE])


## The band along a V neck [param deep] pixels long.
static func _neckline(c: BodyPainter, deep: int, tones: PackedColorArray) -> void:
	var top: int = _rows(c).x - 1
	for k: int in deep:
		var inner: int = roundi((1.0 - k / float(deep)) * 9.0) + 1
		for s: int in [-1, 1]:
			c.dot(BodyPainter.column(s, inner), top + k, tones[PortraitTones.LIGHT])
			c.dot(BodyPainter.column(s, inner + 1), top + k, tones[PortraitTones.OUTLINE])


## The round, ribbed neck of a jumper or T-shirt.
static func _crew_neck(c: BodyPainter, tones: PackedColorArray) -> void:
	var top: int = _rows(c).x
	for k: int in 10:
		var y: int = top + 1 - k * k / 25
		for s: int in [-1, 1]:
			c.dot(BodyPainter.column(s, k + 1), y, tones[PortraitTones.LIGHT])
			c.dot(BodyPainter.column(s, k + 1), y - 1, tones[PortraitTones.LIGHT])
			c.dot(BodyPainter.column(s, k + 1), y + 1, tones[PortraitTones.OUTLINE])


## Two patch pockets with flaps, their tops on row [param y].
static func _pockets(c: BodyPainter, y: int, tones: PackedColorArray) -> void:
	for s: int in [-1, 1]:
		var near: int = BodyPainter.column(s, 6)
		var far: int = BodyPainter.column(s, 14)
		c.hline(near, far, y, tones[PortraitTones.LIGHT])
		c.hline(near, far, y + 3, tones[PortraitTones.OUTLINE])
		c.hline(near, far, y + 11, tones[PortraitTones.SHADOW - 1])
		c.vline(near, y + 4, y + 10, tones[PortraitTones.SHADOW])
		c.vline(far, y + 4, y + 10, tones[PortraitTones.SHADOW])


static func _straps(c: BodyPainter, tones: PackedColorArray) -> void:
	var rows: Vector2i = _rows(c)
	for s: int in [-1, 1]:
		for k: int in 4:
			var tone: int = [2, 4, 3, 1][k]
			c.vline(BodyPainter.column(s, 11 + k), rows.x + 2, rows.y, tones[tone])


## A name badge on the chest.
static func _badge(c: BodyPainter) -> void:
	var paper: PackedColorArray = PortraitTones.cloth("#d8d2c4")
	var x: int = BodyPainter.MIDDLE + 7
	var y: int = _rows(c).x + 18
	for k: int in 5:
		c.hline(x, x + 7, y + k, paper[PortraitTones.LIGHT if k < 4 else PortraitTones.SHADOW])
	c.hline(x + 1, x + 4, y + 2, Color.html(PortraitRamp.ACCENTS["science"]))


## High-visibility panels with a pale reflective band.
static func _vest(c: BodyPainter) -> void:
	var tones: PackedColorArray = PortraitTones.cloth(_accent(c))
	var sy: float = BodyParts.shoulder_y(c) + 1.5
	var low: float = BodyParts.waist_y(c) - 4
	var half: int = c.depth - 2 if c.direction == "side" else c.hip - 1
	var panel: BodyShape = BodyShape.rect(CX - half, sy, CX + half, low)
	if c.direction == "front":
		var x: float = CX + 0.5
		var v := PackedVector2Array(
			[Vector2(x - 6.0, sy - 1), Vector2(x + 6.0, sy - 1), Vector2(x, sy + 18)]
		)
		panel = panel.minus(BodyShape.poly(v))
	c.shaded(panel, tones)
	var band: PackedColorArray = PortraitTones.cloth("#d8d8cc")
	c.shaded(BodyShape.rect(CX - half, low - 8, CX + half, low - 6.5), band)
	if c.direction == "front":
		c.vline(BodyPainter.MIDDLE, BodyShape.pixel(sy + 18), BodyShape.pixel(low), tones[0])
