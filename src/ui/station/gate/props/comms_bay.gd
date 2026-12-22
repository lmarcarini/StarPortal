class_name CommsBay
extends ConsoleBay
## The communications bay of the portal console (replaces HAIL and HAIL TEAM): a phosphor scope
## showing the carrier (a live trace while someone can answer, a flat line and NO CARRIER
## otherwise), two channel toggles (WORLD and TEAM), a round speaker grille and a gooseneck
## microphone on a base with a push-to-talk key, its LED blinking while someone can answer. Until
## the Lab has made the Ring radio (S18) the bay is an empty slot in the panel: a bare recess
## nobody can press.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The bay's size.
const BAY_SIZE: Vector2 = Vector2(400, 200)

const _SCOPE: Rect2 = Rect2(20, 22, 214, 118)
const _PLASTIC: Color = Color8(32, 33, 35)

## True when the TEAM channel is selected (a team of ours is on the Ring's world).
var team_channel: bool = false
## False until the Ring radio is researched: the slot is empty.
var fitted: bool = true:
	set = set_fitted


func _ready() -> void:
	size = BAY_SIZE
	custom_minimum_size = BAY_SIZE


func bay_name() -> String:
	return "PORTAL_BAY_COMMS"


## Fits the radio or leaves the slot empty: an empty slot takes no pointer and no focus.
func set_fitted(on: bool) -> void:
	if fitted == on:
		return
	fitted = on
	mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
	if not on:
		_set_hot(false)


func can_act() -> bool:
	return fitted and super()


func _paint_bay() -> void:
	PanelPaint.face(self, Rect2(Vector2.ZERO, size))
	PanelPaint.screws(self, Rect2(Vector2.ZERO, size))
	if not fitted:
		_paint_empty()
		return
	_paint_scope()
	_toggle(Vector2(40, 162), "WORLD", not team_channel)
	_toggle(Vector2(130, 162), "TEAM", team_channel)
	_paint_speaker(Vector2(360, 52))
	_paint_mic(Rect2(252, 140, 136, 36))
	PanelPaint.stencil(self, Vector2(252, 194), "COMMS", 14)


## The empty slot: a dark opening with its mounting rails and the capped end of a cable.
func _paint_empty() -> void:
	var slot: Rect2 = Rect2(Vector2.ZERO, size).grow(-24.0)
	PanelPaint.recess(self, slot)
	for x: float in [slot.position.x + 14.0, slot.end.x - 22.0]:
		draw_rect(Rect2(x, slot.position.y + 6.0, 8.0, slot.size.y - 6.0), Color8(26, 28, 30))
		for k: int in 4:
			draw_circle(Vector2(x + 4.0, slot.position.y + 24.0 + 34.0 * k), 2.5, PanelPaint.SEAM)
	var cable: Curve2D = Curve2D.new()
	cable.add_point(
		Vector2(slot.get_center().x - 40.0, slot.position.y), Vector2.ZERO, Vector2(0, 60)
	)
	cable.add_point(slot.get_center() + Vector2(24, 26), Vector2(-50, 20), Vector2.ZERO)
	var points: PackedVector2Array = cable.tessellate()
	draw_polyline(points, Color8(4, 4, 5), 9.0, true)
	draw_polyline(points, Color8(38, 40, 42), 5.0, true)
	var cap: Rect2 = Rect2(slot.get_center() + Vector2(22, 17), Vector2(24, 16))
	RefPaint.gradient(self, cap, 3.0, [Color8(70, 72, 74), Color8(38, 40, 42)])


func _paint_scope() -> void:
	var lit: bool = can_act()
	PanelPaint.screen(self, _SCOPE, lit)
	var green: Color = PanelPaint.PHOSPHOR
	var mid: float = _SCOPE.get_center().y + 8.0
	for x: float in range(int(_SCOPE.position.x) + 12, int(_SCOPE.end.x) - 10, 28):
		draw_line(
			Vector2(x, _SCOPE.position.y + 24),
			Vector2(x, _SCOPE.end.y - 6),
			Color(green, 0.08),
			1.0
		)
	draw_line(
		Vector2(_SCOPE.position.x + 6, mid), Vector2(_SCOPE.end.x - 6, mid), Color(green, 0.12), 1.0
	)
	var trace: PackedVector2Array = []
	var t: float = get_time()
	for i: int in 80:
		var u: float = float(i) / 79.0
		var x: float = lerpf(_SCOPE.position.x + 8, _SCOPE.end.x - 8, u)
		var wave: float = sin(u * 26.0 + t * 6.0) * sin(u * 3.0 + t) * 22.0 if lit else 0.0
		trace.append(Vector2(x, mid + wave))
	draw_polyline(trace, Color(green, 0.25), 5.0, true)
	draw_polyline(trace, green, 1.8, true)
	var top: Vector2 = _SCOPE.position + Vector2(10, 18)
	var channel: String = "CH TEAM" if team_channel else "CH WORLD"
	draw_string(RefText.MONO_BOLD, top, channel, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, green)
	var carrier: String = "CARRIER" if lit else "NO CARRIER"
	draw_string(
		RefText.MONO,
		top + Vector2(110, 0),
		carrier,
		HORIZONTAL_ALIGNMENT_RIGHT,
		84,
		13,
		Color(green, 1.0 if lit else 0.5)
	)
	PanelPaint.scanlines(self, _SCOPE)


func _toggle(at: Vector2, label: String, up: bool) -> void:
	draw_circle(at, 9.0, PanelPaint.SEAM)
	draw_circle(at, 7.0, Color8(110, 113, 116))
	var tip: Vector2 = at + Vector2(0, -16 if up else 16)
	draw_line(at, tip, Color8(190, 192, 194), 5.0, true)
	draw_circle(tip, 3.5, Color8(220, 222, 224))
	PanelPaint.led(self, at + Vector2(22, -6), PanelPaint.PHOSPHOR, up)
	PanelPaint.stencil(self, at + Vector2(14, 18), label, 13)


func _paint_speaker(centre: Vector2) -> void:
	draw_circle(centre, 33.0, PanelPaint.SEAM)
	draw_circle(centre, 30.0, Color8(26, 27, 29))
	for ring: int in 3:
		var r: float = 7.0 + ring * 8.0
		var holes: int = 6 + ring * 6
		for i: int in holes:
			draw_circle(centre + Vector2.from_angle(TAU * i / holes) * r, 2.6, Color8(6, 6, 7))
	draw_circle(centre, 3.0, Color8(6, 6, 7))


func _paint_mic(base: Rect2) -> void:
	draw_polygon(RefPaint.rounded(base.grow(2.0), 6.0), [PanelPaint.SEAM])
	RefPaint.gradient(self, base, 5.0, [_PLASTIC.lightened(0.2), _PLASTIC])
	var ptt: Rect2 = Rect2(base.position + Vector2(base.size.x - 46, 10), Vector2(34, 18))
	draw_rect(ptt.grow(1.5), PanelPaint.SEAM)
	RefPaint.gradient(self, ptt, 3.0, [Color8(150, 40, 30), Color8(96, 22, 16)])
	PanelPaint.stencil(self, base.position + Vector2(10, 26), "PTT", 13)
	var neck: Curve2D = Curve2D.new()
	var foot: Vector2 = base.position + Vector2(30, 0)
	var head: Vector2 = foot + Vector2(8, -72)
	neck.add_point(foot, Vector2.ZERO, Vector2(0, -50))
	neck.add_point(head, Vector2(-40, 10), Vector2.ZERO)
	var points: PackedVector2Array = neck.tessellate()
	draw_polyline(points, PanelPaint.SEAM, 9.0, true)
	draw_polyline(points, Color8(70, 72, 74), 6.0, true)
	for i: int in range(0, points.size(), 2):
		draw_circle(points[i], 3.0, Color8(90, 92, 94))
	var cap: Rect2 = Rect2(head + Vector2(-6, -16), Vector2(52, 32))
	draw_polygon(RefPaint.rounded(cap.grow(2.0), 15.0), [PanelPaint.SEAM])
	RefPaint.gradient(self, cap, 14.0, [Color8(80, 83, 86), Color8(38, 40, 42)])
	for x: float in range(int(cap.position.x) + 20, int(cap.end.x) - 6, 6):
		draw_line(Vector2(x, cap.position.y + 6), Vector2(x, cap.end.y - 6), PanelPaint.SEAM, 2.0)
	var lit: bool = can_act() and fmod(get_time() * 1.2, 1.0) < 0.6
	PanelPaint.led(self, cap.position + Vector2(10, 16), PanelPaint.PHOSPHOR, lit)
