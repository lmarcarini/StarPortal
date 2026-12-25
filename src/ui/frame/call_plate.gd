class_name CallPlate
extends Button
## The top bar's call key (interface-reference.md section 4, top_call): one square key with
## the handset and a lamp. While a call waits the handset and the lamp are amber and the
## caller is the hover text; otherwise both are dark. No caller name or portrait on the key:
## not every call is the Committee's, and the name did not fit (owner, 2026-12-16). A click
## answers (through the time bar's call lamp, which submits the command).
## Bible: docs/content/interface-reference.md section 4

## True on the Ring overlay: the key is there only while a call waits, with the caller's name
## and ANSWER on it.
var on_ring: bool = false:
	set(value):
		on_ring = value
		refresh()

var _call: Button = null
var _face: CallFace = CallFace.new()


func _init() -> void:
	name = &"CallPlate"
	focus_mode = Control.FOCUS_ALL
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())
	pressed.connect(_on_pressed)
	_face.position = Vector2(9, 9)
	_face.size = Vector2(66, 66)
	add_child(_face)


## Follows [param call_button] (the time bar's call lamp).
func setup(call_button: Button) -> void:
	_call = call_button


## Whether a call waits and may be answered now.
func is_waiting() -> bool:
	return _call != null and _call.visible


## Redraws from the call lamp.
func refresh() -> void:
	disabled = not is_waiting() or _call.disabled
	focus_mode = Control.FOCUS_ALL if is_waiting() else Control.FOCUS_NONE
	tooltip_text = _call.tooltip_text if is_waiting() else ""
	visible = is_waiting() or not on_ring
	_face.visible = on_ring
	if on_ring and SimClock.simulation != null:
		_face.show_caller(SimClock.simulation.state)
	queue_redraw()


func _on_pressed() -> void:
	if is_waiting() and not _call.disabled:
		_call.pressed.emit()
		refresh()


## The caller's face, their name and ANSWER under it; the phone's disc when they have no face.
func _draw_ringing() -> void:
	RingPaint.capsule(self, Rect2(Vector2.ZERO, size), 12.0)
	var frame: Rect2 = Rect2(_face.position, _face.size)
	if _face.has_face():
		draw_rect(frame.grow(2.0), RingPaint.BRONZE_LOW)
	else:
		RingPaint.disc(self, frame.get_center(), 30.0, true)
		RefIcons.draw(self, &"phone", frame.grow(-18.0), RefPaint.INK)
	var hot: bool = is_hovered() or has_focus(true)
	var name_style: RefText = RefText.make(RefText.LABEL, 25, RefPaint.TEXT)
	var caller: String = RefFit.clipped(name_style, _call.text, size.x - 102.0)
	name_style.draw(self, Vector2(90, 28), caller, "lm")
	var ink: Color = Color.WHITE if hot else RefPaint.AMBER_HI
	RefIcons.draw(self, &"phone", Rect2(90, 47, 22, 22), ink)
	RefText.make(RefText.LABEL, 23, ink).draw(self, Vector2(120, 59), tr(&"RING_ANSWER"), "lm")


func _draw() -> void:
	if on_ring:
		if is_waiting():
			_draw_ringing()
		return
	RefPaint.steel_plate(self, Rect2(Vector2.ZERO, size), false, true)
	var waiting: bool = is_waiting()
	var lamp: Vector2 = Vector2(size.x - 14.0, 14.0)
	if waiting:
		RefPaint.lamp_on(self, lamp, 6.0, RefPaint.AMBER)
	else:
		RefPaint.lamp_off(self, lamp, 6.0, false)
	var ink: Color = RefPaint.AMBER if waiting else RefPaint.DIM.darkened(0.35)
	var icon: float = 34.0
	RefIcons.draw(
		self, &"phone", Rect2((size - Vector2(icon, icon)) * 0.5, Vector2(icon, icon)), ink
	)
	if has_focus(true):
		RefPaint.outline(self, Rect2(Vector2.ZERO, size).grow(2.0), RefPaint.AMBER_HI, 2.0)
