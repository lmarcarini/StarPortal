class_name DialSphere
extends Button
## The round glass sphere in the middle of the alien device, pressed to dial. No label. It
## charges violet as the seals fill, pulses once all seven are set, swirls while the Ring
## locks the seals and flares when the wormhole opens. A refusal shakes it (the panel does).
## Bible: docs/content/interface-rethink.md section 4 (Gate, Composing)

## What the sphere shows.
enum Mode { REST, READY, LOCKING, OPEN }

## Glass inks: the deep body, the violet charge, the bright core.
const DEEP: Color = Color8(10, 6, 24)
const BODY: Color = Color8(42, 22, 96)
const CHARGE: Color = Color8(157, 114, 255)
const CORE: Color = Color8(240, 232, 255)
## Pulse cycles per second when ready; swirl turns per second while locking.
const PULSE_HZ: float = 0.6
const SWIRL_HZ: float = 1.4

var _mode: Mode = Mode.REST
var _charge: float = 0.0
var _time: float = 0.0


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	flat = true
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


## Shows [param filled] of [param total] seals set (the charge).
func set_charge(filled: int, total: int) -> void:
	_charge = clampf(float(filled) / float(maxi(1, total)), 0.0, 1.0)
	if _mode == Mode.REST or _mode == Mode.READY:
		set_mode(Mode.READY if filled >= total else Mode.REST)
	queue_redraw()


## Switches what the sphere shows to [param mode].
func set_mode(mode: Mode) -> void:
	_mode = mode
	set_process(mode != Mode.REST)
	queue_redraw()


## What the sphere shows.
func get_mode() -> Mode:
	return _mode


func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= minf(size.x, size.y) * 0.5


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5
	var energy: float = _energy()
	for step: int in 6:
		draw_circle(c, r * (1.0 + 0.1 * step), Color(CHARGE, 0.05 * energy))
	for step: int in 8:
		var share: float = 1.0 - step / 8.0
		draw_circle(c, r * share, DEEP.lerp(BODY, step / 7.0))
	if _mode == Mode.LOCKING or _mode == Mode.OPEN:
		_draw_swirl(c, r * 0.86, energy)
	for step: int in 6:
		var share: float = 0.7 - step * 0.11
		draw_circle(c, r * share, Color(CHARGE.lerp(CORE, step / 5.0), 0.16 * energy))
	draw_circle(c + Vector2(-r * 0.3, -r * 0.42), r * 0.2, Color(1, 1, 1, 0.16))
	draw_circle(c + Vector2(-r * 0.3, -r * 0.42), r * 0.1, Color(1, 1, 1, 0.22))
	draw_arc(c, r - 1.5, 0, TAU, 64, Color8(58, 42, 110), 3.0, true)
	if is_hovered():
		draw_circle(c, r, Color(1, 1, 1, 0.04))
	if has_focus(true):
		draw_arc(c, r + 4.0, 0, TAU, 64, Color(CORE, 0.7), 2.0, true)


func _draw_swirl(c: Vector2, r: float, energy: float) -> void:
	var speed: float = SWIRL_HZ if _mode == Mode.LOCKING else 0.15
	var start: float = _time * TAU * speed
	for arm: int in 3:
		var from: float = start + arm * TAU / 3.0
		draw_arc(c, r, from, from + 1.1, 24, Color(CHARGE, 0.45 * energy), r * 0.12, true)


func _energy() -> float:
	match _mode:
		Mode.READY:
			return 0.75 + 0.25 * sin(_time * TAU * PULSE_HZ)
		Mode.LOCKING:
			return 1.0
		Mode.OPEN:
			return 1.3
	return 0.15 + 0.6 * _charge
