@abstract class_name ConsoleBay
extends Control
## One control of the portal console (PortalConsole): the place on the view where the player clicks
## a part of the 3D panel to act. It draws only its label (ConsoleCallout), under the pointer or
## with focus: its name and what a click does, or why it is off; PortalConsole warms and moves the
## part itself. A bay that cannot act does nothing. A bay not fitted yet is a blank plate nobody
## can press. Subclasses name the bay (bay_name).
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The bay was clicked or accepted while it could act.
signal pressed

## The label's colour while a click acts.
const RIM: Color = Color(1.0, 0.78, 0.4)

## IconKey.KeyState value: what the bay can do now.
var state: int = IconKey.KeyState.READY
## The label's second line: what a click does, or why it does nothing (a translation key).
var hint: String = ""
## False while the bay's equipment is not made yet: the slot is empty.
var fitted: bool = true:
	set = set_fitted

var _hot: bool = false
var _glow: float = 0.0


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_set_hot.bind(true))
	mouse_exited.connect(_set_hot.bind(false))
	visibility_changed.connect(_set_hot.bind(false))


## True when a press acts: the bay is fitted, and READY or ACTIVE.
func can_act() -> bool:
	return fitted and (state == IconKey.KeyState.READY or state == IconKey.KeyState.ACTIVE)


## Fits the bay's equipment or leaves the slot empty: an empty slot takes no pointer and no focus.
func set_fitted(on: bool) -> void:
	if fitted == on:
		return
	fitted = on
	mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
	if not on:
		_set_hot(false)


## Presses the bay as a click would.
func press() -> void:
	if visible and can_act():
		pressed.emit()


## True while the bay is lit (pointer over it or focus on it).
func is_lit() -> bool:
	return _hot or has_focus()


## How far its light has come up (0 to 1).
func get_glow() -> float:
	return _glow


## The bay's name on its label (a translation key).
@abstract func bay_name() -> String


## The label's second line, translated.
func line() -> String:
	return tr(hint)


func _process(delta: float) -> void:
	var was: float = _glow
	_glow = move_toward(_glow, 1.0 if is_lit() else 0.0, delta * 8.0)
	if _glow > 0.0 or was > 0.0:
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


func _draw() -> void:
	ConsoleCallout.draw(self, tr(bay_name()), line(), RIM if can_act() else RefPaint.DIM, _glow)
