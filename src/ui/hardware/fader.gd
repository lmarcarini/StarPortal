class_name Fader
extends Control
## A volume fader of the interface reference: the label at the left, a slotted steel track
## with a steel knob, and the value as a percentage at the right. 0 to 100 %. Mouse click or
## drag sets the value; left and right (keyboard arrows, gamepad D-pad or stick) move it in
## 5 % steps. Focusable like the keys (amber outline). Draws itself.
## Bible: docs/content/m17-sound.md section 6

## The value changed (by the player), 0.0 to 1.0.
signal value_changed(value: float)
## The player let go: the mouse button came up, or a keyboard or gamepad step was made.
signal released

## Step of the keyboard and gamepad, as a fraction.
const STEP: float = 0.05
## Width of the label column and of the readout column, in pixels.
const LABEL_W: float = 170.0
const READOUT_W: float = 72.0

## The label, a translation key or text.
var label: String = "":
	set(value):
		label = value
		queue_redraw()

var _value: float = 1.0
var _dragging: bool = false
var _hovered: bool = false


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(520, 48)
	for event: Signal in [focus_entered, focus_exited]:
		event.connect(queue_redraw)
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))


## The value, 0.0 to 1.0.
func get_value() -> float:
	return _value


## Sets the value (clamped to 0..1) and emits [signal value_changed] when it changed.
func set_value(value: float) -> void:
	var clamped: float = clampf(value, 0.0, 1.0)
	if is_equal_approx(clamped, _value):
		return
	_value = clamped
	queue_redraw()
	value_changed.emit(_value)


## Shows [param value] without emitting anything (a setting changed elsewhere).
func set_value_no_signal(value: float) -> void:
	_value = clampf(value, 0.0, 1.0)
	queue_redraw()


## The value as a whole percentage, as the readout shows it.
func percent() -> int:
	return roundi(_value * 100.0)


## The track's slot, in this control's coordinates.
func track_rect() -> Rect2:
	var x: float = LABEL_W
	return Rect2(x, size.y * 0.5 - 7.0, maxf(size.x - LABEL_W - READOUT_W, 1.0), 14.0)


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		_dragging = button.pressed
		if button.pressed:
			grab_focus()
			_set_from_x(button.position.x)
		else:
			released.emit()
		accept_event()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _dragging:
		_set_from_x(motion.position.x)
		accept_event()
		return
	if event.is_action_pressed(&"ui_left", true):
		_step(-STEP)
	elif event.is_action_pressed(&"ui_right", true):
		_step(STEP)
	else:
		return
	accept_event()


func _set_hovered(on: bool) -> void:
	_hovered = on
	queue_redraw()


func _step(delta: float) -> void:
	set_value(snappedf(_value, STEP) + delta)
	released.emit()


func _set_from_x(x: float) -> void:
	var track: Rect2 = track_rect()
	set_value(snappedf((x - track.position.x) / track.size.x, 0.01))


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	if _hovered or _dragging:
		draw_polygon(RefPaint.rounded(rect, 6.0), [Color(1, 1, 1, 0.06)])
	RefText.make(RefText.LABEL, 17, RefPaint.TEXT, 1.5).draw(
		self, Vector2(14, size.y * 0.5 + 1), tr(label).to_upper(), "lm"
	)
	var track: Rect2 = track_rect()
	draw_polygon(RefPaint.rounded(track, 7.0), [Color8(10, 10, 9)])
	var lit: Rect2 = Rect2(track.position + Vector2(2, 3), Vector2(track.size.x * _value, 8))
	if _value > 0.0:
		draw_rect(
			Rect2(lit.position, Vector2(maxf(lit.size.x - 2.0, 0.0), lit.size.y)),
			RefPaint.AMBER.darkened(0.45)
		)
	var knob_x: float = track.position.x + track.size.x * _value
	var knob: Rect2 = Rect2(knob_x - 12.0, size.y * 0.5 - 17.0, 24.0, 34.0)
	RefPaint.key(self, knob, RefPaint.KeyStyle.STEEL)
	draw_line(
		Vector2(knob_x, knob.position.y + 6), Vector2(knob_x, knob.end.y - 6), RefPaint.AMBER, 2.0
	)
	var readout: String = "%d%%" % percent()
	RefText.make(RefText.LABEL, 17, RefPaint.AMBER, 1.0).draw(
		self, Vector2(size.x - 12.0, size.y * 0.5 + 1), readout, "rm"
	)
	if has_focus(true):
		RefPaint.outline(self, rect.grow(3.0), RefPaint.AMBER_HI, 2.0)
