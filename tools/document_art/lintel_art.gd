extends RefCounted
## Pell's rubbing of the lintel's four pieces, in the order they lay on the bench. The stone
## reads left to right: each broken edge fits only the piece beside it, and the stone's own two
## ends are cut straight. A notch in the top edge marks the first carving. Tool
## code only, used by tools/gen_document_art.gd.
## Bible: docs/content/m15-puzzles.md (Puzzle 2)

const Canvas := preload("res://tools/document_art/art_canvas.gd")

const SIZE := Vector2i(1600, 400)
const PAPER := Color(0.93, 0.91, 0.85)
const BENCH := Color(0.62, 0.62, 0.63)
const GRAPHITE := Color(0.33, 0.33, 0.35)
const PENCIL := Color(0.28, 0.28, 0.3)
## The pieces in the stone's order: the address, left to right.
const PIECES: Array[Array] = [[35, 19], [10], [15, 5], [6, 4]]
## The order the pieces lay in on the bench, by index into PIECES.
const LAID: Array[int] = [2, 0, 3, 1]
const TOP: float = 50.0
const HEIGHT: float = 270.0
const CARVING: float = 140.0
## Bare stone at each side of a piece, and the paper between pieces.
const MARGIN: float = 40.0
const GAP: float = 60.0
## The three breaks, left to right along the stone: x offset (px) and height (0 to 1) of each
## corner from top to bottom. A piece's right edge and the next one's left edge share a break.
const BREAKS: Array[Array] = [
	[Vector2(0, 0), Vector2(0, 0.3), Vector2(34, 0.5), Vector2(0, 0.7), Vector2(0, 1)],
	[Vector2(-20, 0), Vector2(-20, 0.5), Vector2(20, 0.5), Vector2(20, 1)],
	[
		Vector2(0, 0),
		Vector2(0, 0.12),
		Vector2(-30, 0.25),
		Vector2(0, 0.38),
		Vector2(0, 0.62),
		Vector2(-30, 0.75),
		Vector2(0, 0.88),
		Vector2(0, 1),
	],
]


## The rubbing.
static func rubbing(glyphs: Dictionary[int, GlyphDef]) -> Canvas:
	var canvas := Canvas.new(SIZE, BENCH, 1958)
	canvas.grain(0.06)
	var left: float = (SIZE.x - _laid_width()) * 0.5
	for index: int in LAID:
		_draw_piece(canvas, glyphs, index, left)
		left += width_of(index) + GAP
	canvas.text("LINTEL, SHED, AS LAID. T.P.", Vector2i(1070, 362), 3, PENCIL)
	return canvas


## Width in pixels of piece [param index] between its two edges' zero lines.
static func width_of(index: int) -> float:
	return MARGIN * 2.0 + PIECES[index].size() * CARVING


static func _laid_width() -> float:
	var total: float = GAP * (LAID.size() - 1)
	for index: int in LAID:
		total += width_of(index)
	return total


static func _draw_piece(
	canvas: Canvas, glyphs: Dictionary[int, GlyphDef], index: int, left: float
) -> void:
	var outline: PackedVector2Array = _edge(index, left + width_of(index))
	var near: PackedVector2Array = _edge(index - 1, left)
	near.reverse()
	outline.append_array(near)
	canvas.fill_polygon(outline, PAPER)
	outline.append(outline[0])
	canvas.polyline(outline, 4.0, GRAPHITE)
	for slot: int in PIECES[index].size():
		var glyph: int = PIECES[index][slot]
		var corner := Vector2(left + MARGIN + slot * CARVING + 10.0, TOP + 75.0)
		canvas.glyph(glyphs[glyph], Rect2(corner, Vector2.ONE * 120.0), 6.0, GRAPHITE)
	if index == 0:
		_start_notch(canvas, Vector2(left + MARGIN + CARVING * 0.5, TOP))


## The notch cut down into the stone's top edge at [param edge], over the first carving.
static func _start_notch(canvas: Canvas, edge: Vector2) -> void:
	var cut := PackedVector2Array(
		[edge + Vector2(-22, -2), edge + Vector2(0, 34), edge + Vector2(22, -2)]
	)
	canvas.fill_polygon(cut, GRAPHITE)


## Break [param index] at [param x], top to bottom; the stone's own ends are straight.
static func _edge(index: int, x: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	if index < 0 or index >= BREAKS.size():
		return PackedVector2Array([Vector2(x, TOP), Vector2(x, TOP + HEIGHT)])
	for corner: Vector2 in BREAKS[index]:
		points.append(Vector2(x + corner.x, TOP + corner.y * HEIGHT))
	return points
