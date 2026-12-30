class_name AddressScreen
extends ConsoleScreen
## The address screen of the portal console: the address the Ring is on, one cell for each of its
## eight seals (CallerTrace). A cell fills as its seal locks, with its glyph or "?" while the
## caller's origin cannot be traced. A call reads in amber, one of our teams in green.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Incoming calls)

const SIZE: Vector2 = Vector2(1064, 400)
const _CELL: Vector2 = Vector2(106, 108)
const _STEP: float = 120.0
const _FIRST: Vector2 = Vector2(54, 136)

## What it shows.
var trace: CallerTrace = CallerTrace.new()

var _icons: Array[GlyphIcon] = []


func _init() -> void:
	size = SIZE
	for index: int in CallerTrace.SEALS:
		var icon := GlyphIcon.new()
		icon.size = Vector2(88, 88)
		icon.position = _FIRST + Vector2(9.0 + index * _STEP, 10.0)
		icon.glow = 0.6
		add_child(icon)
		_icons.append(icon)


func _paint() -> void:
	var ink: Color = AMBER if trace.tone == CallerTrace.Tone.WARNING else PHOSPHOR
	_write(Vector2(INSET + 8, 82), trace.title, 66, ink)
	if not trace.glyphs.is_empty():
		var count: String = "%d/%d" % [trace.seals, CallerTrace.SEALS]
		var style: RefText = RefText.make(RefText.MONO_BOLD, 66, ink)
		style.draw(self, Vector2(size.x - INSET - 8, 82), count, "rm")
	for index: int in CallerTrace.SEALS:
		_paint_cell(index, ink)
	_write(Vector2(INSET + 8, 310), trace.caption, 62, ink)


func _paint_cell(index: int, ink: Color) -> void:
	var cell := Rect2(_FIRST + Vector2(index * _STEP, 0), _CELL)
	var lit: bool = index < trace.seals
	draw_rect(cell, Color(ink, 0.16 if lit else 0.04))
	draw_rect(cell, Color(ink, 0.9 if lit else 0.25), false, 5.0)
	var glyph: int = trace.glyphs[index] if index < trace.glyphs.size() else -1
	var icon: GlyphIcon = _icons[index]
	icon.visible = lit and glyph >= 0
	if icon.visible:
		icon.glyph_index = glyph
		icon.add_theme_color_override(&"line_color", ink.lightened(0.3))
		icon.add_theme_color_override(&"star_color", ink.lightened(0.3))
	elif lit:
		RefText.make(RefText.MONO_BOLD, 74, ink).draw(self, cell.get_center(), "?", "mm")
