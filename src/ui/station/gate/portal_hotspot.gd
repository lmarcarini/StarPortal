class_name PortalHotspot
extends Control
## The open Ring as a way back into the portal view: while a wormhole is open and the view is not
## up, a slow pulsing glow rings the horizon and a ripple runs out from its centre, so it reads as
## live and clickable; under the pointer it brightens. A click anywhere on the Ring, its stone
## included (owner 2026-12-20), asks for the view.
## A layer of the Gate station (over the horizon).
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal view)

## The Ring was clicked: open the portal view.
signal portal_pressed

## The glow's colour: the Ring's blue.
const GLOW: Color = Color8(120, 200, 255)
## Pulses per second, and ripples per second.
const PULSE_HZ: float = 0.7
const RIPPLE_HZ: float = 0.45

## When false the hotspot stays dark (the portal view is up).
var active: bool = true

var _simulation: Simulation = null
var _station: StationScene = null
var _time: float = 0.0
var _hot: bool = false


func _init() -> void:
	name = "PortalHotspot"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE
	mouse_entered.connect(func() -> void: _hot = true)
	mouse_exited.connect(func() -> void: _hot = false)


func _ready() -> void:
	HoverCard.attach(self, "PORTAL_HELP_ENTER")


## Follows [param simulation]'s Ring over [param station].
func bind(simulation: Simulation, station: StationScene) -> void:
	_simulation = simulation
	_station = station


## True while the glow shows and a click opens the view.
func is_live() -> bool:
	return (
		active
		and _simulation != null
		and _station != null
		and _simulation.state.gate.mode == GateState.RingMode.LOCKED
	)


func _process(delta: float) -> void:
	_time += delta
	mouse_filter = Control.MOUSE_FILTER_STOP if is_live() else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _has_point(point: Vector2) -> bool:
	if not is_live():
		return false
	var reach: float = maxf(_station.radius(&"ring_outer"), _station.radius(&"ring_inner"))
	return point.distance_to(_station.anchor(&"ring_inner")) <= reach


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and is_live():
		portal_pressed.emit()
		accept_event()


func _draw() -> void:
	if not is_live():
		return
	var c: Vector2 = _station.anchor(&"ring_inner")
	var r: float = _station.radius(&"ring_inner")
	if r <= 0.0:
		return
	var pulse: float = 0.5 + 0.5 * sin(_time * TAU * PULSE_HZ)
	var strength: float = (0.55 if _hot else 0.3) + 0.25 * pulse
	for step: int in 5:
		var width: float = r * (0.03 + 0.025 * step)
		draw_arc(c, r * (1.0 + 0.02 * step), 0, TAU, 96, Color(GLOW, strength * 0.22), width, true)
	var ripple: float = fmod(_time * RIPPLE_HZ, 1.0)
	draw_arc(c, r * ripple, 0, TAU, 96, Color(GLOW, 0.35 * (1.0 - ripple) * strength), 3.0, true)
	if _hot:
		draw_circle(c, r, Color(GLOW, 0.08))
