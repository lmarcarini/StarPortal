extends RefCounted
## The two rows of glyphs the night watchman drew in his sleep, one row a night, on lined
## paper: the same seven, with the fifth and sixth changed over. Only the second night's order
## is an address. Tool code only, used by tools/gen_document_art.gd.
## Bible: docs/content/m15-puzzles.md (Puzzle 4)

const Canvas := preload("res://tools/document_art/art_canvas.gd")

const SIZE := Vector2i(1400, 760)
const PAPER := Color(0.93, 0.91, 0.84)
const RULE := Color(0.45, 0.55, 0.72, 0.35)
const INK := Color(0.12, 0.15, 0.3)
const PENCIL := Color(0.45, 0.45, 0.47)
const FIRST_NIGHT: Array[int] = [35, 10, 24, 19, 8, 29, 15]
const SECOND_NIGHT: Array[int] = [35, 10, 24, 19, 29, 8, 15]
const LEFT: float = 70.0
const STEP: float = 182.0


## The sheet.
static func drawings(glyphs: Dictionary[int, GlyphDef]) -> Canvas:
	var canvas := Canvas.new(SIZE, PAPER, 1959)
	for y: int in range(40, SIZE.y, 40):
		canvas.line(Vector2(0, y), Vector2(SIZE.x - 1, y), 1.0, RULE)
	_night(canvas, glyphs, FIRST_NIGHT, 50)
	canvas.text("FIRST NIGHT, 19 JUNE", Vector2i(70, 50), 4, INK)
	_night(canvas, glyphs, SECOND_NIGHT, 400)
	canvas.text("SECOND NIGHT, 21 JUNE", Vector2i(70, 400), 4, INK)
	canvas.grain(0.03)
	return canvas


## One night's row under its heading at [param top], the two that changed underlined.
static func _night(
	canvas: Canvas, glyphs: Dictionary[int, GlyphDef], night: Array[int], top: int
) -> void:
	for place: int in night.size():
		var corner := Vector2(LEFT + place * STEP, top + 60)
		canvas.glyph(glyphs[night[place]], Rect2(corner, Vector2.ONE * 160.0), 7.0, INK)
	var from: float = LEFT + 4 * STEP
	var under: float = top + 240
	canvas.line(Vector2(from, under), Vector2(from + STEP + 160.0, under), 4.0, PENCIL)
	canvas.text("CHANGED", Vector2i(roundi(from) + 60, top + 256), 4, PENCIL)
