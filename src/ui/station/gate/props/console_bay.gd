@abstract class_name ConsoleBay
extends Control
## One bay of the portal console (PortalConsole): a section of the panel the player clicks to act.
## The base handles the reach: under the pointer or with focus a warm rim lights the bay's edge, a
## callout above it names the bay and says "click" (or why it is off), and the cursor is a hand. A
## bay that cannot act does nothing. A bay not fitted yet is an empty slot in the panel: a bare
## recess nobody can press. Subclasses paint the bay (_paint_bay) in its own rect and name it
## (bay_name).
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The bay was clicked or accepted while it could act.
signal pressed

## The rim light and callout colours.
const RIM: Color = Color(1.0, 0.78, 0.4)
const CALLOUT_BG: Color = Color(0.05, 0.06, 0.07, 0.92)
## The callout's size and its gap above the bay.
const CALLOUT: Vector2 = Vector2(220, 56)
const CALLOUT_GAP: float = 40.0

## IconKey.KeyState value: what the bay can do now.
var state: int = IconKey.KeyState.READY
## The callout's second line: what a click does, or why it does nothing (a translation key).
var hint: String = ""
## False while the bay's equipment is not made yet: the slot is empty.
var fitted: bool = true:
	set = set_fitted

var _hot: bool = false
var _glow: float = 0.0
var _time: float = 0.0


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_set_hot.bind(true))
	mouse_exited.connect(_set_hot.bind(false))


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


## Seconds since the bay was made: for blinking LEDs and moving traces.
func get_time() -> float:
	return _time


## The bay's name on its callout (a translation key).
@abstract func bay_name() -> String

## Paints the bay in its own rect.
@abstract func _paint_bay() -> void


func _process(delta: float) -> void:
	_time += delta
	_glow = move_toward(_glow, 1.0 if is_lit() else 0.0, delta * 8.0)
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
	if fitted:
		_paint_bay()
	else:
		_paint_empty()
	if _glow <= 0.0:
		return
	var rim: Color = RIM if can_act() else Color(0.7, 0.7, 0.7)
	for width: float in [10.0, 5.0, 2.0]:
		var a: float = _glow * (0.12 if width > 8.0 else 0.3 if width > 3.0 else 0.9)
		draw_rect(Rect2(Vector2.ZERO, size).grow(width * 0.5), Color(rim, a), false, width)
	_paint_callout(rim)


## The empty slot: a dark opening with its mounting rails and the capped end of a cable.
func _paint_empty() -> void:
	PanelPaint.face(self, Rect2(Vector2.ZERO, size))
	PanelPaint.screws(self, Rect2(Vector2.ZERO, size))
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


func _paint_callout(rim: Color) -> void:
	var box: Rect2 = Rect2(Vector2((size.x - CALLOUT.x) * 0.5, -CALLOUT_GAP - CALLOUT.y), CALLOUT)
	var stem: float = box.position.x + box.size.x * 0.5
	draw_line(Vector2(stem, box.end.y), Vector2(stem, 0), Color(rim, _glow), 2.0)
	draw_rect(box, Color(CALLOUT_BG, CALLOUT_BG.a * _glow))
	draw_rect(box, Color(rim, 0.6 * _glow), false, 1.5)
	var font: Font = RefText.LABEL
	var text: Color = Color(RefPaint.TEXT, _glow)
	draw_string(
		font,
		box.position + Vector2(14, 24),
		tr(bay_name()),
		HORIZONTAL_ALIGNMENT_LEFT,
		box.size.x - 28,
		20,
		text
	)
	var second: Color = Color(rim if can_act() else RefPaint.DIM, _glow)
	draw_string(
		RefText.LABEL_MEDIUM,
		box.position + Vector2(14, 46),
		tr(hint),
		HORIZONTAL_ALIGNMENT_LEFT,
		box.size.x - 28,
		15,
		second
	)
