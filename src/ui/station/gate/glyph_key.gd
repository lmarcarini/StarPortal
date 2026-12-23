class_name GlyphKey
extends Button
## One of the 36 glyphs on the alien device's face: no key cap and no name, only the glyph
## in neon, turned to follow its ring. It brightens under the pointer, flashes when pressed
## and glows when it is in the address (a pencilled guess glows faint violet). A round hit
## area at least 72 px across.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Composing)

## The key was pressed.
signal glyph_pressed(glyph: int)

## Key side at 1080p and 100%, never under it.
const SIDE: float = 96.0
## Smallest side, in pixels.
const MIN_SIDE: float = 72.0
## Neon inks: resting, under the pointer, lit, pencilled guess.
const INK_REST: Color = Color8(63, 191, 174)
const INK_HOVER: Color = Color8(159, 247, 232)
const INK_LIT: Color = Color8(244, 255, 252)
const INK_GUESS: Color = Color8(201, 178, 255)
## Seconds a press flash takes to fade.
const FLASH_SECONDS: float = 0.5
## Ink of a dimmed glyph (the face while the Ring dials).
const INK_DIM: Color = Color8(32, 92, 86)
## Halo of an engaged glyph.
const HALO: Color = Color8(196, 255, 244)

var _glyph: int = -1
var _lit: bool = false
var _guess: bool = false
var _marked: bool = false
var _flash: float = 0.0
var _dimmed: bool = false
var _engaged: bool = false
var _icon: GlyphIcon = GlyphIcon.new()


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	flat = true
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _ready() -> void:
	custom_minimum_size = HwMetrics.target(self, Vector2(SIDE, SIDE))
	size = custom_minimum_size
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)
	resized.connect(_fit_icon)
	mouse_entered.connect(_tint)
	mouse_exited.connect(_tint)
	focus_entered.connect(_tint)
	focus_exited.connect(_tint)
	pressed.connect(_on_pressed)
	_fit_icon()
	_tint()
	set_process(false)


## Shows glyph [param glyph], turned to follow its ring.
func setup(glyph: int) -> void:
	_glyph = glyph
	_icon.glyph_index = glyph
	_icon.rotation = RadialLayout.turn_of(glyph)


## The glyph.
func get_glyph() -> int:
	return _glyph


## Lights or darkens the key.
func set_lit(on: bool) -> void:
	_lit = on
	_tint()


## True when lit.
func is_lit() -> bool:
	return _lit


## Shows the glyph as a pencilled guess (faint violet) or not.
func set_guess(on: bool) -> void:
	_guess = on
	_tint()


## Marks the key as a glyph seen in the clipped document (Glyph frequency, S04).
func set_marked(on: bool) -> void:
	_marked = on
	queue_redraw()


## Dims the glyph (the face while the Ring dials) or brings it back.
func set_dimmed(on: bool) -> void:
	_dimmed = on
	if not on:
		_engaged = false
	_tint()


## Engages the glyph as the Ring takes its seal: a white flare that settles to a bright halo.
func engage() -> void:
	_engaged = true
	_flash = 1.0
	set_process(true)
	_tint()


## True while the glyph is engaged.
func is_engaged() -> bool:
	return _engaged


## True when marked.
func is_marked() -> bool:
	return _marked


## True while a press flash is fading.
func is_flashing() -> bool:
	return _flash > 0.0


func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= minf(size.x, size.y) * 0.5


func _on_pressed() -> void:
	_flash = 1.0
	set_process(true)
	glyph_pressed.emit(_glyph)


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta / FLASH_SECONDS)
	if _flash <= 0.0:
		set_process(false)
	_tint()


func _fit_icon() -> void:
	var side: float = minf(size.x, size.y)
	_icon.size = Vector2(side, side)
	_icon.position = (size - _icon.size) * 0.5
	_icon.pivot_offset = _icon.size * 0.5


func _tint() -> void:
	var hot: bool = is_hovered() or has_focus()
	var ink: Color = INK_REST
	var glow: float = 0.3
	if hot:
		ink = INK_HOVER
		glow = 0.55
	if _guess:
		ink = INK_GUESS
		glow = 0.5
	if _lit:
		ink = INK_LIT
		glow = 1.0
	if _dimmed:
		ink = INK_LIT if _engaged else INK_DIM
		glow = 1.0 if _engaged else 0.0
	ink = ink.lerp(Color.WHITE, _flash * 0.7)
	_icon.glow = minf(1.0, glow + _flash)
	_icon.add_theme_color_override(&"line_color", ink)
	_icon.add_theme_color_override(&"star_color", ink)
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5
	if _engaged:
		for step: int in 6:
			draw_circle(c, r * (1.25 - step * 0.17), Color(HALO, 0.06 + 0.1 * _flash))
	elif (_lit and not _dimmed) or _flash > 0.0:
		var light: float = maxf(0.35 if _lit else 0.0, _flash)
		for step: int in 4:
			var share: float = 1.0 - step * 0.2
			draw_circle(c, r * share, Color(INK_REST, 0.05 * light))
	if _marked:
		draw_circle(c + Vector2(r * 0.7, -r * 0.7), 4.0, RefPaint.AMBER)
	if has_focus(true):
		draw_arc(c, r - 2.0, 0, TAU, 40, Color(INK_HOVER, 0.6), 2.0, true)
