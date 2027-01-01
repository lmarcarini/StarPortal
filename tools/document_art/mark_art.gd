extends RefCounted
## The seven traveller's marks (docs/content/act1-locations.md section 5): a single glyph inside
## a ring of notches, as an analyst copies it by pencil rubbing. The notch count is the glyph's
## place in an address. Tool code only, used by tools/gen_document_art.gd.
## Bible: docs/content/act1-locations.md section 5, art-and-audio.md

const Canvas := preload("res://tools/document_art/art_canvas.gd")

const PAPER := Color(0.9, 0.88, 0.82)
const STONE := Color(0.62, 0.6, 0.57, 0.3)
const CARVED := Color(0.22, 0.22, 0.24)
const SIZE := Vector2i(600, 600)
const CENTER := Vector2(300, 270)
const RING_RADIUS: float = 190.0
const NOTCH_LENGTH: float = 46.0
const ART_SEED: int = 1962
## Names no location: the player names them, and the document's title shows that name.
const LABEL: String = "CARVED MARK. PENCIL RUBBING"


## The rubbing of [param glyph] inside a ring of [param notches].
static func mark(glyph: GlyphDef, notches: int) -> Canvas:
	var canvas := Canvas.new(SIZE, PAPER, ART_SEED + notches)
	canvas.dot(CENTER, RING_RADIUS + NOTCH_LENGTH + 30.0, STONE)
	canvas.polyline(_circle(RING_RADIUS), 7.0, CARVED)
	for index: int in notches:
		var angle: float = -PI / 2.0 + TAU * index / notches
		var direction := Vector2(cos(angle), sin(angle))
		var from: Vector2 = CENTER + direction * (RING_RADIUS - 4.0)
		canvas.line(from, from + direction * NOTCH_LENGTH, 11.0, CARVED)
	var box := Rect2(CENTER - Vector2.ONE * 80.0, Vector2.ONE * 160.0)
	canvas.glyph(glyph, box, 7.0, CARVED)
	var width: int = Canvas.text_width(LABEL, 3)
	canvas.text(LABEL, Vector2i(roundi(CENTER.x) - width / 2, 548), 3, CARVED)
	canvas.grain(0.04)
	return canvas


static func _circle(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for step: int in 97:
		var angle: float = TAU * step / 96.0
		points.append(CENTER + Vector2(cos(angle), sin(angle)) * radius)
	return points
