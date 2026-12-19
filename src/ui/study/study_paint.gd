class_name StudyPaint
extends RefCounted
## Draws the six study icons (docs/content/m18-simple-record.md section 4) as line icons on any
## CanvasItem: a shield (Threats), two peaks (Terrain), a DNA helix tilted 45 degrees (Life), a
## cut gem (Resources), an open teardrop (Hydrology) and a column (Ruins); and the green NEW tag.
## Geometry follows the approved mock-up (docs/playtest/ui-redesign/m18-study-icons.png). Pure
## drawing: call from _draw().
## Bible: docs/content/m18-simple-record.md section 4

const _S := StudySubjects.Subject
## Green of the NEW tag.
const NEW_GREEN: Color = Color8(40, 110, 60)
## Paper-coloured text on the NEW tag.
const NEW_TEXT: Color = Color8(240, 236, 220)


## Draws [param subject] centred on [param centre], [param px] pixels across, in [param ink].
static func draw(
	item: CanvasItem, subject: StudySubjects.Subject, centre: Vector2, px: float, ink: Color
) -> void:
	var r: float = px * 0.5
	var width: float = maxf(1.5, px / 11.0)
	match subject:
		_S.THREATS:
			_shield(item, centre, r, ink, width)
		_S.TERRAIN:
			_peaks(item, centre, r, ink, width)
		_S.LIFE:
			_helix(item, centre, r, ink, width)
		_S.RESOURCES:
			_gem(item, centre, r, ink, width)
		_S.HYDROLOGY:
			_drop(item, centre, r, ink, width)
		_S.RUINS:
			_column(item, centre, r, ink, width)


## Draws the green NEW tag with its left-middle at [param left_mid], text [param px] high.
static func draw_new_tag(item: CanvasItem, left_mid: Vector2, label: String, px: int) -> void:
	var text: RefText = RefText.make(RefText.LABEL, px, NEW_TEXT)
	var box: Rect2 = Rect2(
		left_mid - Vector2(0, px * 0.65), Vector2(text.width(label) + 8.0, px * 1.3)
	)
	item.draw_rect(box, NEW_GREEN)
	text.draw(item, box.get_center() + Vector2(0, 1), label, "mm")


static func _p(c: Vector2, r: float, x: float, y: float) -> Vector2:
	return c + Vector2(x * r, y * r)


static func _shield(item: CanvasItem, c: Vector2, r: float, ink: Color, w: float) -> void:
	var points := PackedVector2Array(
		[
			_p(c, r, -0.8, -0.7),
			_p(c, r, 0, -1),
			_p(c, r, 0.8, -0.7),
			_p(c, r, 0.8, 0),
			_p(c, r, 0, 1),
			_p(c, r, -0.8, 0),
			_p(c, r, -0.8, -0.7),
		]
	)
	item.draw_polyline(points, ink, w, true)
	item.draw_line(_p(c, r, 0, -0.5), _p(c, r, 0, 0.45), ink, w, true)


static func _peaks(item: CanvasItem, c: Vector2, r: float, ink: Color, w: float) -> void:
	var points := PackedVector2Array(
		[
			_p(c, r, -1, 0.7),
			_p(c, r, -0.25, -0.6),
			_p(c, r, 0.2, 0.1),
			_p(c, r, 0.5, -0.3),
			_p(c, r, 1, 0.7),
			_p(c, r, -1, 0.7),
		]
	)
	item.draw_polyline(points, ink, w, true)


## Two strands crossing twice with a rung at each widest point, tilted 45 degrees.
static func _helix(item: CanvasItem, c: Vector2, r: float, ink: Color, w: float) -> void:
	var a: float = r * 0.62
	var top: float = -r * 1.05
	var span: float = 2.1 * r
	var steps: int = 24
	for sign: float in [1.0, -1.0]:
		var points := PackedVector2Array()
		for i: int in steps + 1:
			var x: float = sign * a * sin(float(i) / steps * TAU + PI * 0.5)
			points.append(c + Vector2(x, top + span * i / steps).rotated(PI * 0.25))
		item.draw_polyline(points, ink, w, true)
	for f: float in [0.0, 0.5, 1.0]:
		var y: float = top + span * f
		var left: Vector2 = c + Vector2(-a * 0.6, y).rotated(PI * 0.25)
		var right: Vector2 = c + Vector2(a * 0.6, y).rotated(PI * 0.25)
		item.draw_line(left, right, ink, maxf(1.0, w - 1.0), true)


static func _gem(item: CanvasItem, c: Vector2, r: float, ink: Color, w: float) -> void:
	var points := PackedVector2Array(
		[
			_p(c, r, -0.9, -0.25),
			_p(c, r, -0.45, -0.8),
			_p(c, r, 0.45, -0.8),
			_p(c, r, 0.9, -0.25),
			_p(c, r, 0, 1),
			_p(c, r, -0.9, -0.25),
		]
	)
	item.draw_polyline(points, ink, w, true)
	item.draw_line(_p(c, r, -0.9, -0.25), _p(c, r, 0.9, -0.25), ink, w, true)
	var thin: float = maxf(1.0, w - 1.0)
	item.draw_line(_p(c, r, -0.3, -0.25), _p(c, r, 0, 1), ink, thin, true)
	item.draw_line(_p(c, r, 0.3, -0.25), _p(c, r, 0, 1), ink, thin, true)


## One open teardrop: an arc around the bottom and two lines up to the tip.
static func _drop(item: CanvasItem, c: Vector2, r: float, ink: Color, w: float) -> void:
	var centre: Vector2 = _p(c, r, 0, 0.3)
	var radius: float = r * 0.66
	var start: float = deg_to_rad(-35.0)
	var finish: float = deg_to_rad(215.0)
	item.draw_arc(centre, radius, start, finish, 24, ink, w, true)
	var tip: Vector2 = _p(c, r, 0, -1)
	item.draw_line(centre + Vector2.from_angle(start) * radius, tip, ink, w, true)
	item.draw_line(centre + Vector2.from_angle(finish) * radius, tip, ink, w, true)


static func _column(item: CanvasItem, c: Vector2, r: float, ink: Color, w: float) -> void:
	item.draw_rect(Rect2(_p(c, r, -0.8, -1), Vector2(1.6 * r, 0.3 * r)), ink, false, w)
	item.draw_rect(Rect2(_p(c, r, -0.8, 0.7), Vector2(1.6 * r, 0.3 * r)), ink, false, w)
	for k: float in [-0.4, 0.0, 0.4]:
		item.draw_line(_p(c, r, k, -0.6), _p(c, r, k, 0.6), ink, w, true)
