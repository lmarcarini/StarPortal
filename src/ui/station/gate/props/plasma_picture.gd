class_name PlasmaPicture
extends Control
## The plasma inside the instability gauge's jar (PlasmaGauge), drawn into a viewport of its own
## that the portal console's model shows behind the jar's glass: threads curling from the
## electrode, more of them, faster and hotter the wilder the gauge is.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The picture's size, and how much larger than its own drawing units it is.
const ENLARGED: float = 3.0
const GLASS: Rect2 = Rect2(0, 0, 92, 156)
## Fewest and most threads of plasma, and the points of each.
const THREADS_LEAST: float = 4.0
const THREADS_MOST: float = 15.0
const POINTS: int = 18
const WHITE_HOT: Color = Color(1.0, 0.86, 1.0)

var _gauge: PlasmaGauge = null
var _time: float = 0.0


## Shows [param gauge].
func _init(gauge: PlasmaGauge) -> void:
	_gauge = gauge
	size = GLASS.size * ENLARGED


func _process(delta: float) -> void:
	# The plasma's own time runs faster the wilder it is.
	_time += delta * (0.5 + 4.0 * _gauge.get_wildness())
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(ENLARGED, ENLARGED))
	_paint_plasma()


func _ink() -> Color:
	return _gauge.ink()


## 1 most of the time; a wild plasma flickers.
func _flicker() -> float:
	var beat: float = sin(_time * 5.3) * sin(_time * 8.9 + 1.7)
	return 1.0 - 0.4 * _gauge.get_wildness() * maxf(beat, 0.0)


func _paint_plasma() -> void:
	draw_colored_polygon(RefPaint.rounded(GLASS, 40.0), Color(0.05, 0.02, 0.1, 0.82))
	var ink: Color = _ink()
	var centre: Vector2 = GLASS.get_center()
	var beat: float = _flicker()
	for i: int in 7:
		var haze: Vector2 = Vector2(0.62, 1.0) * (1.0 - 0.13 * i)
		draw_set_transform(centre * ENLARGED, 0.0, haze * ENLARGED)
		draw_circle(Vector2.ZERO, 70.0, Color(ink, (0.035 + 0.07 * _gauge.get_wildness()) * beat))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(ENLARGED, ENLARGED))
	var threads: float = lerpf(THREADS_LEAST, THREADS_MOST, _gauge.get_wildness())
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
		var bend: float = (
			sin(u * 4.0 + _time * 1.3 + seed_at) * lerpf(9.0, 14.0, _gauge.get_wildness())
		)
		bend += sin(u * 17.0 - _time * 3.1 + seed_at * 3.0) * 7.0 * _gauge.get_wildness()
		bend += (
			sin(u * 41.0 + _time * 7.7 + seed_at * 5.0)
			* 4.0
			* _gauge.get_wildness()
			* _gauge.get_wildness()
		)
		path.append(_inside(from.lerp(to, u) + side * bend * sin(u * PI)))
	var ink: Color = _ink()
	draw_polyline(path, Color(ink, 0.13 * strength), 9.0, true)
	draw_polyline(path, Color(ink, 0.38 * strength), 4.0, true)
	var core: Color = ink.lerp(WHITE_HOT, 0.45 + 0.4 * _gauge.get_wildness())
	draw_polyline(path, Color(core, 0.9 * strength), 1.4 + 0.8 * _gauge.get_wildness(), true)
	draw_circle(path[-1], 3.0 + 2.0 * _gauge.get_wildness(), Color(core, 0.5 * strength))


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
		draw_circle(
			centre, 11.0 + 5.0 * (4 - i), Color(ink, (0.07 + 0.08 * _gauge.get_wildness()) * beat)
		)
	draw_circle(centre, 10.0, ink.lerp(WHITE_HOT, 0.35 + 0.5 * _gauge.get_wildness()))
	draw_circle(centre - Vector2(3, 3), 4.0, Color(1, 1, 1, 0.75))
