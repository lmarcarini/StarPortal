extends RefCounted
## The excavation photo (M14-03): the dig team's flash photograph of the sill stone at SILL's
## far Ring, seven glyphs in a single row, cut deep and plain, read left to right in the order
## the address is entered. Tool code only, used by tools/gen_document_art.gd.
## Bible: docs/content/location-record.md section 1

const Canvas := preload("res://tools/document_art/art_canvas.gd")

const SIZE := Vector2i(1400, 500)
const DIRT := Color(0.24, 0.17, 0.12)
const SLAB := Color(0.5, 0.42, 0.37)
const CUT := Color(0.1, 0.07, 0.06)
const TAPE := Color(0.9, 0.8, 0.25)
const STAMP := Color(0.95, 0.93, 0.88)
## SILL's seven glyphs, in entry order.
const SILL_ANSWER: Array[int] = [35, 24, 29, 10, 19, 22, 8]


## The photo: slab in the dirt, a scale tape under it, the seven glyphs along it.
static func excavation_photo(glyphs: Dictionary[int, GlyphDef]) -> Canvas:
	var canvas := Canvas.new(SIZE, DIRT, 2026)
	canvas.fill_rect(Rect2(40, 90, 1320, 300), SLAB)
	canvas.fill_rect(Rect2(40, 90, 1320, 14), SLAB.lightened(0.15))
	for place: int in SILL_ANSWER.size():
		var box := Rect2(57 + place * 186, 162, 170, 170)
		canvas.glyph(glyphs[SILL_ANSWER[place]], box, 9.0, CUT)
	canvas.fill_rect(Rect2(40, 410, 1320, 22), TAPE)
	for tick: int in range(0, 1320, 66):
		canvas.line(Vector2(40 + tick, 410), Vector2(40 + tick, 432), 2.0, CUT)
	canvas.text("SILL STONE. EXCAVATION. SEAL ORDER LEFT TO RIGHT", Vector2i(40, 450), 3, STAMP)
	canvas.grain(0.05)
	canvas.vignette(0.5)
	return canvas
