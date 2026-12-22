class_name DroneControlBay
extends ConsoleBay
## The Drone's controls on the portal console (replaces DRONE): a phosphor scope with the Drone
## seen from above and its status, two flight sticks and a big launch key under its lamps. The
## Drone itself rests on its station in the hall (DroneStation3D). Docked and ready, the launch
## key glows green; while the Drone is out the scope sweeps and the lamps blink amber; when it
## cannot fly the key is dark. The slot is empty until the Survey Drone is researched (E03); then
## the controls warn in amber that the Drone bay must be built, and later that the Drone is lost.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The bay's size.
const BAY_SIZE: Vector2 = Vector2(560, 200)
## The lamps' colour while the Drone is out.
const AMBER: Color = Color(1.0, 0.68, 0.2)

const _SCOPE: Rect2 = Rect2(22, 22, 230, 146)
const _STICKS: Array[Vector2] = [Vector2(312, 96), Vector2(396, 96)]
const _KEY: Rect2 = Rect2(452, 62, 84, 84)
const _KEY_ON: Color = Color8(70, 168, 84)
const _KEY_OFF: Color = Color8(44, 58, 47)

## True while the Drone rests on its station.
var docked: bool = true
## True while the Drone is out.
var out: bool = false
## False until the Gate Room's Drone bay is built.
var built: bool = true
## True while a lost Drone is being rebuilt.
var rebuilding: bool = false


func _ready() -> void:
	size = BAY_SIZE
	custom_minimum_size = BAY_SIZE


func bay_name() -> String:
	return "PORTAL_BAY_DRONE"


## True when the status is a warning: something must be built before the Drone can fly.
func is_warning() -> bool:
	return not built or not (docked or out or rebuilding)


## The scope's status line (a translation key).
func status_key() -> String:
	if not built:
		return "PORTAL_DRONE_NO_BAY"
	if out:
		return "PORTAL_DRONE_OUT"
	if not docked:
		return "PORTAL_DRONE_REBUILDING" if rebuilding else "PORTAL_DRONE_NONE"
	return "PORTAL_DRONE_READY" if can_act() else "PORTAL_DRONE_STANDBY"


func _paint_bay() -> void:
	PanelPaint.face(self, Rect2(Vector2.ZERO, size))
	PanelPaint.screws(self, Rect2(Vector2.ZERO, size))
	_paint_scope()
	for stick: Vector2 in _STICKS:
		_paint_stick(stick)
	PanelPaint.stencil(self, Vector2(293, 152), "LIFT", 13)
	PanelPaint.stencil(self, Vector2(371, 152), "STEER", 13)
	_paint_launch_key()
	PanelPaint.stencil(self, Vector2(22, 190), "DRONE CONTROL", 14)


func _paint_scope() -> void:
	PanelPaint.screen(self, _SCOPE, docked or out or is_warning())
	var green: Color = PanelPaint.PHOSPHOR
	var middle: Vector2 = _SCOPE.position + Vector2(160, 84)
	for ring: float in [24.0, 48.0]:
		draw_arc(middle, ring, 0.0, TAU, 40, Color(green, 0.14), 1.0, true)
	draw_line(middle - Vector2(54, 0), middle + Vector2(54, 0), Color(green, 0.1), 1.0)
	draw_line(middle - Vector2(0, 54), middle + Vector2(0, 54), Color(green, 0.1), 1.0)
	if out:
		var sweep: Vector2 = Vector2.from_angle(get_time() * 2.4) * 48.0
		draw_line(middle, middle + sweep, Color(green, 0.7), 2.0, true)
		draw_circle(middle + Vector2(20, -26), 3.0, green)
	elif docked:
		_paint_plan(middle, green)
	var at: Vector2 = _SCOPE.position + Vector2(12, 24)
	var status: String = tr(status_key())
	var ink: Color = AMBER if is_warning() else green
	draw_string(RefText.MONO_BOLD, at, status, HORIZONTAL_ALIGNMENT_LEFT, 206, 16, ink)
	for i: int in 3:
		var y: float = _SCOPE.position.y + 62.0 + 26.0 * i
		var label: String = ["PWR", "LNK", "CAM"][i]
		var from: Vector2 = Vector2(_SCOPE.position.x + 12, y)
		draw_string(RefText.MONO, from, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(green, 0.7))
		for k: int in 4:
			var cell: Rect2 = Rect2(from + Vector2(32 + 9 * k, -9), Vector2(6, 9))
			draw_rect(cell, Color(green, 0.8 if docked or out else 0.15))
	PanelPaint.scanlines(self, _SCOPE)


## The Drone from above at [param at]: its hull, four arms and their rotors.
func _paint_plan(at: Vector2, ink: Color) -> void:
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var tip: Vector2 = at + corner * Vector2(26, 20)
		draw_line(at, tip, ink, 2.0, true)
		draw_arc(tip, 10.0, 0.0, TAU, 20, ink, 1.5, true)
		var blade: Vector2 = Vector2.from_angle(get_time() * 2.5 * corner.x * corner.y) * 8.0
		draw_line(tip - blade, tip + blade, Color(ink, 0.6), 1.5, true)
	draw_colored_polygon(RefPaint.rounded(Rect2(at - Vector2(17, 8), Vector2(34, 16)), 7.0), ink)


func _paint_stick(at: Vector2) -> void:
	draw_circle(at, 34.0, PanelPaint.SEAM)
	draw_circle(at, 31.0, Color8(30, 32, 34))
	draw_arc(at, 25.0, 0.0, TAU, 32, Color(1, 1, 1, 0.08), 2.0, true)
	for turn: int in 4:
		var way: Vector2 = Vector2.from_angle(TAU * turn / 4.0)
		draw_line(at + way * 25.0, at + way * 29.0, Color(1, 1, 1, 0.3), 2.0)
	draw_circle(at + Vector2(2, 4), 17.0, Color(0, 0, 0, 0.5))
	draw_circle(at, 16.0, Color8(18, 19, 20))
	draw_circle(at, 14.0, Color8(62, 65, 68))
	draw_circle(at + Vector2(-2, -3), 9.0, Color8(84, 88, 92))


func _paint_launch_key() -> void:
	var ready_now: bool = docked and can_act()
	draw_rect(_KEY.grow(7.0), PanelPaint.SEAM)
	draw_rect(_KEY.grow(5.0), RefPaint.HAZARD_YELLOW.darkened(0.25))
	draw_rect(_KEY.grow(1.0), PanelPaint.SEAM)
	var tint: Color = _KEY_ON if ready_now else _KEY_OFF
	RefPaint.gradient(self, _KEY, 5.0, [tint.lightened(0.2), tint.darkened(0.25)])
	if ready_now:
		draw_rect(_KEY.grow(9.0), Color(_KEY_ON, 0.12))
	var ink: Color = Color(1, 1, 1, 0.9 if ready_now else 0.25)
	var tip: Vector2 = _KEY.get_center() - Vector2(0, 20)
	draw_colored_polygon(
		[tip, tip + Vector2(20, 22), tip + Vector2(-20, 22)] as PackedVector2Array, ink
	)
	draw_rect(Rect2(tip + Vector2(-7, 22), Vector2(14, 16)), ink)
	var blink: bool = (out or is_warning()) and fmod(get_time() * 1.6, 1.0) < 0.6
	for i: int in 3:
		var lamp: Vector2 = Vector2(_KEY.position.x + 16 + 26 * i, 36)
		var colour: Color = AMBER if out or is_warning() else PanelPaint.PHOSPHOR
		PanelPaint.led(self, lamp, colour, blink or ready_now)
	PanelPaint.stencil(self, Vector2(_KEY.position.x + 13, 174), "LAUNCH", 14)
