class_name CallPlate
extends Button
## The top bar's call key (interface-reference.md section 4, top_call): one square key with
## the handset and a lamp. While a call waits the handset and the lamp are amber and the
## caller is the hover text; otherwise both are dark. No caller name or portrait on the key:
## not every call is the Committee's, and the name did not fit (owner, 2026-12-16). A click
## answers (through the time bar's call lamp, which submits the command).
## Bible: docs/content/interface-reference.md section 4

var _call: Button = null


func _init() -> void:
	name = &"CallPlate"
	focus_mode = Control.FOCUS_ALL
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())
	pressed.connect(_on_pressed)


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
	queue_redraw()


func _on_pressed() -> void:
	if is_waiting() and not _call.disabled:
		_call.pressed.emit()
		refresh()


func _draw() -> void:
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
