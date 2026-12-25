extends RefCounted
## The papers of the Kindred trail (docs/content/first-contact.md section 3, step 1): charcoal
## rubbings of the old human writing found out in the Waste, and the photograph of the footprints
## under the base. Every rubbing ends with the same line: a road, a house, and the seven glyphs of
## the dead city's address in entry order, so a careful player can dial it without the research.
## Tool code only, used by tools/gen_document_art.gd.
## Bible: docs/content/first-contact.md section 3, art-and-audio.md

const Canvas := preload("res://tools/document_art/art_canvas.gd")

const SIZE := Vector2i(1100, 720)
const PAPER := Color(0.87, 0.84, 0.77)
const CHARCOAL := Color(0.24, 0.23, 0.22, 0.34)
const CUT := Color(0.16, 0.15, 0.15)
const SALT := Color(0.66, 0.63, 0.59)
const PRINT := Color(0.33, 0.3, 0.28)
const CAPTION := Color(0.95, 0.93, 0.88)
## The dead city's seven glyphs, in entry order: the same seven the Spine spells.
const ROAD_HOME: Array[int] = SpineDiscs.CALL
## The signs of the old writing: strokes of points in a unit square.
const SIGNS: Dictionary[StringName, Array] = {
	&"road":
	[[0.3, 0.05, 0.1, 0.95], [0.7, 0.05, 0.9, 0.95], [0.5, 0.2, 0.5, 0.35], [0.5, 0.6, 0.5, 0.75]],
	&"house":
	[[0.1, 0.95, 0.1, 0.45, 0.5, 0.05, 0.9, 0.45, 0.9, 0.95, 0.1, 0.95], [0.5, 0.95, 0.5, 0.65]],
	&"hand":
	[
		[0.3, 0.95, 0.3, 0.1],
		[0.45, 0.95, 0.45, 0.05],
		[0.6, 0.95, 0.6, 0.1],
		[0.75, 0.95, 0.75, 0.2],
		[0.3, 0.7, 0.1, 0.45]
	],
	&"fish":
	[
		[0.05, 0.5, 0.4, 0.2, 0.75, 0.5, 0.4, 0.8, 0.05, 0.5],
		[0.75, 0.5, 0.95, 0.25],
		[0.75, 0.5, 0.95, 0.75]
	],
	&"grain":
	[
		[0.5, 0.95, 0.5, 0.1],
		[0.5, 0.35, 0.25, 0.15],
		[0.5, 0.35, 0.75, 0.15],
		[0.5, 0.6, 0.2, 0.4],
		[0.5, 0.6, 0.8, 0.4]
	],
	&"water":
	[
		[0.05, 0.35, 0.3, 0.2, 0.5, 0.35, 0.7, 0.2, 0.95, 0.35],
		[0.05, 0.7, 0.3, 0.55, 0.5, 0.7, 0.7, 0.55, 0.95, 0.7]
	],
	&"person":
	[
		[0.5, 0.3, 0.5, 0.65],
		[0.2, 0.45, 0.8, 0.45],
		[0.5, 0.65, 0.25, 0.95],
		[0.5, 0.65, 0.75, 0.95],
		[0.4, 0.2, 0.5, 0.08, 0.6, 0.2, 0.5, 0.3, 0.4, 0.2]
	],
	&"star":
	[[0.5, 0.05, 0.5, 0.95], [0.1, 0.5, 0.9, 0.5], [0.2, 0.2, 0.8, 0.8], [0.8, 0.2, 0.2, 0.8]],
}
## The upper lines of each rubbing, by the world that holds it.
const LINES: Dictionary[String, Array] = {
	"harbour":
	[
		[&"person", &"person", &"water", &"fish", &"hand", &"star", &"grain"],
		[&"water", &"star", &"water", &"person", &"fish", &"grain", &"house"],
	],
	"vigil":
	[
		[&"person", &"hand", &"person", &"hand", &"star", &"star", &"star"],
		[&"star", &"person", &"grain", &"water", &"person", &"hand", &"star"],
	],
	"market":
	[
		[&"grain", &"grain", &"hand", &"fish", &"fish", &"hand", &"person"],
		[&"person", &"star", &"grain", &"house", &"water", &"hand", &"fish"],
	],
}


## The three rubbings by file name.
static func rubbings(glyphs: Dictionary[int, GlyphDef]) -> Dictionary[String, Canvas]:
	var images: Dictionary[String, Canvas] = {}
	for world: String in LINES:
		images["writing_%s.png" % world] = _rubbing(glyphs, world)
	return images


## The footprints: bare feet of all sizes over old salt, every one toward the top of the picture.
static func footprints() -> Canvas:
	var canvas := Canvas.new(SIZE, SALT, 5000)
	for _crack: int in 9:
		_crack_line(canvas)
	for walker: int in 9:
		var scale: float = canvas.rng.randf_range(0.5, 1.0)
		var lane := Vector2(70.0 + walker * 118.0, 640.0 + canvas.rng.randf_range(-60.0, 40.0))
		_walk(canvas, lane, scale)
	canvas.text("LEVEL 2. OLD SALT. ALL PRINTS LEAD TO THE RING", Vector2i(40, 682), 3, CAPTION)
	canvas.grain(0.05)
	canvas.vignette(0.55)
	return canvas


static func _rubbing(glyphs: Dictionary[int, GlyphDef], world: String) -> Canvas:
	var canvas := Canvas.new(SIZE, PAPER, world.length() * 211)
	for _stroke: int in 150:
		var at := Vector2(canvas.rng.randf_range(40, 1000), canvas.rng.randf_range(40, 600))
		canvas.line(at, at + Vector2(60, -22), 9.0, Color(CHARCOAL, 0.02))
	for row: int in LINES[world].size():
		var signs: Array = LINES[world][row]
		for column: int in signs.size():
			var sign_id: StringName = signs[column]
			var box := Rect2(90 + column * 136, 60 + row * 170, 92, 112)
			_sign(canvas, sign_id, box, 6.0)
	_road_home(canvas, glyphs)
	canvas.text("CHARCOAL RUBBING. LAST LINE CUT DEEPEST", Vector2i(60, 670), 3, CUT)
	canvas.grain(0.06)
	return canvas


static func _road_home(canvas: Canvas, glyphs: Dictionary[int, GlyphDef]) -> void:
	_sign(canvas, &"road", Rect2(56, 462, 84, 116), 10.0)
	_sign(canvas, &"house", Rect2(166, 462, 92, 116), 10.0)
	for place: int in ROAD_HOME.size():
		var box := Rect2(292 + place * 110, 470, 98, 98)
		canvas.glyph(glyphs[ROAD_HOME[place]], box, 7.0, CUT)


static func _sign(canvas: Canvas, sign_id: StringName, box: Rect2, width: float) -> void:
	for stroke: Array in SIGNS[sign_id]:
		var points := PackedVector2Array()
		for index: int in range(0, stroke.size(), 2):
			var x: float = stroke[index]
			var y: float = stroke[index + 1]
			var shake := Vector2(canvas.rng.randf(), canvas.rng.randf()) * 3.0
			points.append(box.position + Vector2(x, y) * box.size + shake)
		canvas.polyline(points, width, CUT)


## One person's steps from [param start] up the picture, left and right in turn.
static func _walk(canvas: Canvas, start: Vector2, scale: float) -> void:
	var at: Vector2 = start
	var is_left: bool = canvas.rng.randf() < 0.5
	while at.y > -40.0:
		var side: float = -1.0 if is_left else 1.0
		_foot(canvas, at + Vector2(side * 17.0 * scale, 0.0), side, scale)
		at += Vector2(canvas.rng.randf_range(-7.0, 7.0), -112.0 * scale)
		is_left = not is_left


## A bare foot pointing up: heel, sole, ball and five toes, the big toe on the inner side.
static func _foot(canvas: Canvas, at: Vector2, side: float, scale: float) -> void:
	canvas.dot(at + Vector2(0, 26) * scale, 10.0 * scale, PRINT)
	canvas.line(
		at + Vector2(side * 3.0, 22) * scale,
		at + Vector2(side * 3.0, -8) * scale,
		13 * scale,
		PRINT
	)
	canvas.dot(at + Vector2(0, -12) * scale, 13.0 * scale, PRINT)
	for toe: int in 5:
		var across: float = -side * (10.0 - toe * 5.5)
		var up: float = -31.0 + toe * 2.6
		canvas.dot(at + Vector2(across, up) * scale, (5.0 - toe * 0.6) * scale, PRINT)


static func _crack_line(canvas: Canvas) -> void:
	var at := Vector2(canvas.rng.randf_range(0, 1100), canvas.rng.randf_range(0, 720))
	for _step: int in 12:
		var next: Vector2 = at + Vector2.from_angle(canvas.rng.randf_range(-0.9, 0.9)) * 45.0
		canvas.line(at, next, 2.0, Color(PRINT, 0.25))
		at = next
