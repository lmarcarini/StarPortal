@abstract class_name LedgeProp
extends Control
## A prop on the portal view's ledge (PortalLedge): something within reach, drawn in detail in
## the hardware style, that the player clicks to act. The base handles the reach: under the
## pointer or with focus the prop lifts towards the camera and a warm rim light outlines it, the
## cursor is a hand and the hover card names it (or says why it is off). A prop that cannot act
## stays where it is and does nothing. Subclasses paint the prop (_paint_prop) in their own
## space, of size PROP_SIZE, standing on its bottom edge.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal ledge)

## The prop was clicked or accepted while it could act.
signal pressed

## Pixels the prop lifts under the pointer, and seconds it takes.
const LIFT: float = 14.0
const LIFT_SECONDS: float = 0.12
## The rim light.
const RIM: Color = Color(1.0, 0.82, 0.45, 0.55)

## IconKey.KeyState value: what the prop can do now.
var state: int = IconKey.KeyState.READY

var _card: HoverCard = null
var _hot: bool = false
var _lift: float = 0.0
var _time: float = 0.0


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_set_hot.bind(true))
	mouse_exited.connect(_set_hot.bind(false))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## Sets the hover card's line to translation key [param text_key].
func set_help(text_key: String) -> void:
	if _card == null:
		_card = HoverCard.attach(self, text_key)
		return
	_card.set_text(text_key)


## The hover card's line.
func get_help() -> String:
	return "" if _card == null else _card.get_text()


## True when a press acts: the prop is READY or ACTIVE.
func can_act() -> bool:
	return state == IconKey.KeyState.READY or state == IconKey.KeyState.ACTIVE


## Presses the prop as a click would.
func press() -> void:
	if visible and can_act():
		pressed.emit()


## True while the prop is lifted (pointer over it or focus on it, and it can act).
func is_lifted() -> bool:
	return (_hot or has_focus()) and can_act()


## Pixels the prop is lifted by now: a subclass that sets its own draw transform restores
## draw_set_transform(Vector2(0, -_lift_offset())) after it.
func _lift_offset() -> float:
	return _lift


## Seconds since the prop was made: for blinking lamps and idle life.
func get_time() -> float:
	return _time


func _process(delta: float) -> void:
	_time += delta
	var target: float = LIFT if is_lifted() else 0.0
	_lift = move_toward(_lift, target, LIFT / LIFT_SECONDS * delta)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		press()
		accept_event()
	elif event.is_action_pressed(&"ui_accept"):
		press()
		accept_event()


func _set_hot(on: bool) -> void:
	_hot = on
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, -_lift))
	if _lift > 0.0:
		_paint_rim()
	_paint_prop()
	draw_set_transform(Vector2.ZERO)


## The rim light: the prop's outline (_outline) drawn wide and soft behind it.
func _paint_rim() -> void:
	var shape: PackedVector2Array = _outline()
	if shape.is_empty():
		return
	var share: float = _lift / LIFT
	for width: float in [14.0, 8.0, 3.0]:
		var rim: Color = RIM
		rim.a *= share * (0.25 if width > 10.0 else 0.5 if width > 5.0 else 1.0)
		var closed: PackedVector2Array = shape.duplicate()
		closed.append(shape[0])
		draw_polyline(closed, rim, width, true)


## Paints the prop in its own space.
@abstract func _paint_prop() -> void

## The prop's silhouette for the rim light, in its own space.
@abstract func _outline() -> PackedVector2Array
