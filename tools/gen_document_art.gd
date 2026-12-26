extends SceneTree
## Draws the placeholder images of the M1.5 documents into `art/documents/` from the glyph data
## in `data/gate/glyphs/`, so every carving is its palette picture: Pell's sill-stone sketch,
## the lintel rubbing (four pieces whose broken edges fit), the two horizon-camera frames from
## LINTEL (the disc of seven recesses and the fallen glyph, upside down), the watchman's
## drawings, the traveller's marks and the papers of the Kindred trail. Real art
## replaces them later.
##
## Run from the project root, then import:
## `godot --headless --path . --script tools/gen_document_art.gd`
## The output is the same on every run (seeded grain), so re-running it and checking
## `git diff --exit-code art/documents` proves the committed images are the tool's output.
## Tool code only: it is not part of the game and `tools/` is not exported.
## Bible: docs/content/m15-puzzles.md, art-and-audio.md

const Canvas := preload("res://tools/document_art/art_canvas.gd")
const FrameArt := preload("res://tools/document_art/frame_art.gd")
const LintelArt := preload("res://tools/document_art/lintel_art.gd")
const MarkArt := preload("res://tools/document_art/mark_art.gd")
const PhotoArt := preload("res://tools/document_art/photo_art.gd")
const WatchmanArt := preload("res://tools/document_art/watchman_art.gd")
const WritingArt := preload("res://tools/document_art/writing_art.gd")

const GLYPH_DIR: String = "res://data/gate/glyphs"
const OUT_DIR: String = "res://art/documents"

const PAPER := Color(0.93, 0.91, 0.85)
const GRID := Color(0.55, 0.65, 0.8, 0.35)
const PENCIL := Color(0.28, 0.28, 0.3)

## Sill stone, two rows of four, as the design's table lays them out.
const SILL_TOP: Array[int] = [35, 29, 19, 8]
const SILL_BOTTOM: Array[int] = [24, 10, 22, 2]


func _init() -> void:
	var glyphs: Dictionary[int, GlyphDef] = load_glyphs()
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var images: Dictionary[String, Canvas] = {
		"sill_stone.png": sill_stone(glyphs),
		"lintel_rubbing.png": LintelArt.rubbing(glyphs),
		"lintel_frame_1.png": FrameArt.disc_frame(glyphs),
		"lintel_frame_2.png": FrameArt.fragment_frame(glyphs),
		"watchman_drawings.png": WatchmanArt.drawings(glyphs),
		"excavation_photo.png": PhotoArt.excavation_photo(glyphs),
		"footprints.png": WritingArt.footprints(),
	}
	images.merge(WritingArt.rubbings(glyphs))
	images.merge(mark_images(glyphs))
	var failed: bool = glyphs.size() != GateAddress.GLYPH_COUNT
	for file_name: String in images:
		failed = images[file_name].save(OUT_DIR.path_join(file_name)) != OK or failed
	quit(1 if failed else 0)


## The seven traveller's marks, by file name, drawn from ContentCheckMarks.MARKS.
static func mark_images(glyphs: Dictionary[int, GlyphDef]) -> Dictionary[String, Canvas]:
	var images: Dictionary[String, Canvas] = {}
	for mark: Dictionary in ContentCheckMarks.MARKS:
		var world_id: StringName = mark["world"]
		var notches: int = mark["notches"]
		var glyph_index: int = mark["glyph"]
		var world: String = String(world_id).trim_prefix("world_")
		var label: String = "%s. CARVED MARK" % world.to_upper()
		images["mark_%s.png" % world] = MarkArt.mark(glyphs[glyph_index], notches, label)
	return images


## Every GlyphDef under data/gate/glyphs, keyed by index.
static func load_glyphs() -> Dictionary[int, GlyphDef]:
	var glyphs: Dictionary[int, GlyphDef] = {}
	for entry: String in ResourceLoader.list_directory(GLYPH_DIR):
		var path: String = GLYPH_DIR.path_join(entry.trim_suffix(".remap"))
		var def: GlyphDef = load(path) as GlyphDef if path.ends_with(".tres") else null
		if def != null:
			glyphs[def.index] = def
	return glyphs


## Pell's pencil sketch of the sill stone on squared paper.
static func sill_stone(glyphs: Dictionary[int, GlyphDef]) -> Canvas:
	var canvas := Canvas.new(Vector2i(1200, 720), PAPER, 1961)
	for step: int in range(0, 1200, 24):
		canvas.line(Vector2(step, 0), Vector2(step, 719), 1.0, GRID)
	for step: int in range(0, 720, 24):
		canvas.line(Vector2(0, step), Vector2(1199, step), 1.0, GRID)
	var slab := Rect2(100, 80, 1000, 500)
	canvas.fill_rect(slab, Color(0.6, 0.58, 0.55, 0.18))
	var corners := PackedVector2Array(
		[
			slab.position,
			Vector2(slab.end.x, slab.position.y),
			slab.end,
			Vector2(slab.position.x, slab.end.y),
			slab.position
		]
	)
	canvas.polyline(corners, 4.0, PENCIL)
	for column: int in 4:
		var x: float = slab.position.x + 60 + column * 230
		canvas.glyph(glyphs[SILL_TOP[column]], Rect2(x, 120, 180, 180), 6.0, PENCIL)
		canvas.glyph(glyphs[SILL_BOTTOM[column]], Rect2(x, 360, 180, 180), 6.0, PENCIL)
	canvas.text("SILL STONE, GALLOW, FROM ABOVE. T.P.", Vector2i(100, 630), 4, PENCIL)
	canvas.grain(0.03)
	return canvas
