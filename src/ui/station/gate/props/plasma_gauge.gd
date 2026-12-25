class_name PlasmaGauge
extends Control
## The instability gauge (S19): a glass jar of purple plasma standing on the portal console's desk,
## left of the Ring. A calm wormhole leaves a few slow threads curling round the electrode; the more
## unstable it is, the more of them there are, the faster and wilder they lash, and the hotter their
## colour, until a wormhole about to collapse fills the jar with a flickering pink-white storm. It
## shows one of four bands (InstabilityRules.Band). With the Precise scale (S21) its foot also reads
## the instability in percent; 100% is the collapse. Under
## the pointer or with focus a callout names it and says how the plasma looks. Not drawn before the
## research. GateDeskLayer sets the band.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The device's size: the jar on its base.
const GAUGE_SIZE: Vector2 = Vector2(132, 236)
## The jar's glass, in the device's own rect.
const GLASS: Rect2 = Rect2(20, 22, 92, 156)
## How wild the plasma is in each band (0 to 1).
const WILDNESS: Array[float] = [0.08, 0.38, 0.7, 1.0]
## Fewest and most threads of plasma, and the points of each.
const THREADS_LEAST: float = 4.0
const THREADS_MOST: float = 15.0
const POINTS: int = 18
## How fast the plasma settles into a new band, per second.
const EASE: float = 0.7
## The callout, and its gap above the jar.
const CALLOUT: Vector2 = Vector2(270, 56)
const CALLOUT_GAP: float = 14.0
## The plasma's colours: calm, wild, and the heart of a storm.
const VIOLET: Color = Color(0.52, 0.24, 1.0)
const MAGENTA: Color = Color(1.0, 0.28, 0.86)
const WHITE_HOT: Color = Color(1.0, 0.86, 1.0)
const BRASS: Color = Color8(150, 118, 66)

## The band shown.
var band: InstabilityRules.Band = InstabilityRules.Band.CALM
## The instability its foot reads, in percent; -1 before the Precise scale, when it has none.
var reading: int = -1

var _wild: float = WILDNESS[0]
var _time: float = 0.0
var _hot: bool = false
var _show: float = 0.0


func _init() -> void:
	size = GAUGE_SIZE
	custom_minimum_size = GAUGE_SIZE
	focus_mode = Control.FOCUS_ALL
	# The console stands still while its keys wait; the plasma never does.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_HELP
	mouse_entered.connect(func() -> void: _hot = true)
	mouse_exited.connect(func() -> void: _hot = false)
	visibility_changed.connect(func() -> void: _hot = false)


## The callout's second line for [param shown]: how the plasma looks (a translation key).
static func band_key(shown: InstabilityRules.Band) -> String:
	return "PORTAL_GAUGE_" + str(InstabilityRules.Band.find_key(shown))


## How wild the plasma is now (0 to 1): it eases toward the band's.
func get_wildness() -> float:
	return _wild


## Shows the band's plasma at once, without easing.
func snap() -> void:
	_wild = WILDNESS[band]


func _process(delta: float) -> void:
	_wild = move_toward(_wild, WILDNESS[band], EASE * delta)
	# The plasma's own time runs faster the wilder it is.
	_time += delta * (0.5 + 4.0 * _wild)
	_show = move_toward(_show, 1.0 if _hot or has_focus() else 0.0, delta * 8.0)
	queue_redraw()


func _draw() -> void:
	_paint_light()
	_paint_plasma()
	_paint_glass()
	_paint_base()
	if _show > 0.0:
		_paint_callout()


func _ink() -> Color:
	return VIOLET.lerp(MAGENTA, _wild * 0.75)


## 1 most of the time; a wild plasma flickers.
func _flicker() -> float:
	var beat: float = sin(_time * 5.3) * sin(_time * 8.9 + 1.7)
	return 1.0 - 0.4 * _wild * maxf(beat, 0.0)


## The light the plasma throws on the air round the jar and on the desk.
func _paint_light() -> void:
	var ink: Color = _ink()
	var power: float = (0.012 + 0.03 * _wild) * _flicker()
	for i: int in 9:
		draw_circle(GLASS.get_center(), 58.0 + 9.0 * i, Color(ink, power))
	draw_set_transform(Vector2(size.x * 0.5, size.y - 6.0), 0.0, Vector2(1.0, 0.16))
	for i: int in 5:
		draw_circle(Vector2.ZERO, 66.0 + 14.0 * i, Color(ink, power * 1.6))
	draw_set_transform(Vector2.ZERO)


func _paint_plasma() -> void:
	draw_colored_polygon(RefPaint.rounded(GLASS, 40.0), Color(0.05, 0.02, 0.1, 0.82))
	var ink: Color = _ink()
	var centre: Vector2 = GLASS.get_center()
	var beat: float = _flicker()
	for i: int in 7:
		var haze: Vector2 = Vector2(0.62, 1.0) * (1.0 - 0.13 * i)
		draw_set_transform(centre, 0.0, haze)
		draw_circle(Vector2.ZERO, 70.0, Color(ink, (0.035 + 0.07 * _wild) * beat))
	draw_set_transform(Vector2.ZERO)
	var threads: float = lerpf(THREADS_LEAST, THREADS_MOST, _wild)
	for i: int in ceili(threads):
		_paint_thread(i, clampf(threads - i, 0.0, 1.0) * beat)
	_paint_electrode(centre, ink, beat)


## One thread, from the electrode to the glass: its foot wanders round the jar and it bends more,
## and more sharply, the wilder the plasma is.
func _paint_thread(index: int, strength: float) -> void:
	var from: Vector2 = GLASS.get_center()
	var seed_at: float = float(index) * 2.399
	var angle: float = seed_at + _time * 0.35 * (1.0 if index % 2 == 0 else -1.0)
	angle += sin(_time * 0.7 + seed_at) * 0.5
	var to: Vector2 = from + Vector2(cos(angle) * 41.0, sin(angle) * 72.0)
	var side: Vector2 = (to - from).orthogonal().normalized()
	var path: PackedVector2Array = []
	for k: int in POINTS:
		var u: float = float(k) / float(POINTS - 1)
		var bend: float = sin(u * 4.0 + _time * 1.3 + seed_at) * lerpf(9.0, 14.0, _wild)
		bend += sin(u * 17.0 - _time * 3.1 + seed_at * 3.0) * 7.0 * _wild
		bend += sin(u * 41.0 + _time * 7.7 + seed_at * 5.0) * 4.0 * _wild * _wild
		path.append(_inside(from.lerp(to, u) + side * bend * sin(u * PI)))
	var ink: Color = _ink()
	draw_polyline(path, Color(ink, 0.13 * strength), 9.0, true)
	draw_polyline(path, Color(ink, 0.38 * strength), 4.0, true)
	var core: Color = ink.lerp(WHITE_HOT, 0.45 + 0.4 * _wild)
	draw_polyline(path, Color(core, 0.9 * strength), 1.4 + 0.8 * _wild, true)
	draw_circle(path[-1], 3.0 + 2.0 * _wild, Color(core, 0.5 * strength))


## [param at] kept inside the glass.
func _inside(at: Vector2) -> Vector2:
	var from: Vector2 = GLASS.get_center()
	var away: Vector2 = (at - from) / Vector2(42.0, 74.0)
	if away.length() <= 1.0:
		return at
	return from + away.normalized() * Vector2(42.0, 74.0)


func _paint_electrode(centre: Vector2, ink: Color, beat: float) -> void:
	var foot: Vector2 = Vector2(centre.x, GLASS.end.y)
	draw_line(foot, centre, Color8(24, 20, 28), 7.0)
	draw_line(foot - Vector2(1.5, 0), centre - Vector2(1.5, 0), Color8(92, 78, 104), 2.0)
	for i: int in 4:
		draw_circle(centre, 11.0 + 5.0 * (4 - i), Color(ink, (0.07 + 0.08 * _wild) * beat))
	draw_circle(centre, 10.0, ink.lerp(WHITE_HOT, 0.35 + 0.5 * _wild))
	draw_circle(centre - Vector2(3, 3), 4.0, Color(1, 1, 1, 0.75))


## The jar's rim light, its highlights and the brass cap.
func _paint_glass() -> void:
	var outline: PackedVector2Array = RefPaint.rounded(GLASS, 40.0)
	outline.append(outline[0])
	draw_polyline(outline, Color(0.75, 0.72, 0.95, 0.5), 2.0, true)
	draw_polyline(
		RefPaint.rounded(GLASS.grow(-4.0), 36.0), Color(_ink().lightened(0.3), 0.16), 3.0, true
	)
	var left: float = GLASS.position.x + 12.0
	draw_line(Vector2(left, 66), Vector2(left, 134), Color(1, 1, 1, 0.26), 5.0, true)
	draw_line(Vector2(left + 8, 58), Vector2(left + 8, 88), Color(1, 1, 1, 0.14), 3.0, true)
	draw_line(
		Vector2(GLASS.end.x - 10, 84),
		Vector2(GLASS.end.x - 10, 140),
		Color(1, 1, 1, 0.1),
		2.0,
		true
	)
	var cap: Rect2 = Rect2(size.x * 0.5 - 24.0, 12.0, 48.0, 17.0)
	draw_colored_polygon(RefPaint.rounded(cap.grow(1.5), 5.0), PanelPaint.SEAM)
	RefPaint.gradient(self, cap, 4.0, [BRASS.lightened(0.25), BRASS.darkened(0.5)])
	draw_rect(Rect2(size.x * 0.5 - 7.0, 4.0, 14.0, 9.0), PanelPaint.SEAM)
	draw_rect(Rect2(size.x * 0.5 - 5.0, 5.0, 10.0, 8.0), BRASS.darkened(0.2))


## The base: a brass collar, a coil and a steel foot bolted to the desk.
func _paint_base() -> void:
	var middle: float = size.x * 0.5
	var collar: Rect2 = Rect2(middle - 42.0, 168.0, 84.0, 16.0)
	draw_colored_polygon(RefPaint.rounded(collar.grow(1.5), 5.0), PanelPaint.SEAM)
	RefPaint.gradient(self, collar, 4.0, [BRASS.lightened(0.3), BRASS.darkened(0.55)])
	for i: int in 4:
		var ring: Rect2 = Rect2(middle - 32.0, 185.0 + 6.0 * i, 64.0, 5.0)
		RefPaint.gradient(self, ring, 2.0, [Color8(168, 96, 54), Color8(70, 34, 20)])
	var foot: Rect2 = Rect2(8.0, 208.0, size.x - 16.0, 24.0)
	draw_colored_polygon(RefPaint.rounded(foot.grow(1.5), 5.0), PanelPaint.SEAM)
	PanelPaint.face(self, foot)
	PanelPaint.screw(self, foot.position + Vector2(10, 12))
	PanelPaint.screw(self, foot.end - Vector2(10, 12))
	var light: Color = Color(_ink().lightened(0.2), 0.35 * _flicker())
	draw_line(foot.position + Vector2(18, 1), Vector2(foot.end.x - 18, 209), light, 2.0)
	if reading >= 0:
		_paint_reading(foot)


## The number, on a small dark display in the foot.
func _paint_reading(foot: Rect2) -> void:
	var glass: Rect2 = foot.grow_individual(-24.0, -2.0, -24.0, -2.0)
	draw_colored_polygon(RefPaint.rounded(glass, 3.0), Color(0.05, 0.02, 0.1))
	var ink: RefText = RefText.make(RefText.MONO_BOLD, 17, _ink().lightened(0.45), 1.0)
	ink.draw(self, glass.get_center() + Vector2(0, 1), "%d%%" % reading, "mm")


func _paint_callout() -> void:
	var box: Rect2 = Rect2(Vector2((size.x - CALLOUT.x) * 0.5, -CALLOUT_GAP - CALLOUT.y), CALLOUT)
	var rim: Color = _ink().lightened(0.35)
	draw_line(Vector2(size.x * 0.5, box.end.y), Vector2(size.x * 0.5, 4), Color(rim, _show), 2.0)
	draw_rect(box, Color(ConsoleBay.CALLOUT_BG, ConsoleBay.CALLOUT_BG.a * _show))
	draw_rect(box, Color(rim, 0.6 * _show), false, 1.5)
	var room: float = box.size.x - 28.0
	draw_string(
		RefText.LABEL,
		box.position + Vector2(14, 24),
		tr("PORTAL_GAUGE"),
		HORIZONTAL_ALIGNMENT_LEFT,
		room,
		20,
		Color(RefPaint.TEXT, _show)
	)
	draw_string(
		RefText.LABEL_MEDIUM,
		box.position + Vector2(14, 46),
		tr(band_key(band)),
		HORIZONTAL_ALIGNMENT_LEFT,
		room,
		15,
		Color(rim, _show)
	)
