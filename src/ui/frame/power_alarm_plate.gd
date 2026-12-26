class_name PowerAlarmPlate
extends Button
## The top bar's power warning plate (interface-reference.md section 4, top_power): shown only
## while [PowerAlarm] has an alarm, a red lamp and NO POWER (blackout) or OVERLOAD in red.
## Hidden otherwise. A click opens the Base on Energy.
## Bible: docs/content/interface-reference.md section 4

## Asks to show [param view_id] on [param sub_tab].
signal open_view(view_id: StringName, sub_tab: StringName)

## Text key of each alarm.
const LABELS: Dictionary[StringName, StringName] = {
	PowerAlarm.BLACKOUT: &"FRAME_NO_POWER",
	PowerAlarm.OVERLOAD: &"FRAME_OVERLOAD",
}

## True on the Ring overlay: the warning stands with no plate.
var on_ring: bool = false:
	set(value):
		on_ring = value
		queue_redraw()

var _alarm: StringName = PowerAlarm.NONE


func _init() -> void:
	name = &"PowerAlarmPlate"
	visible = false
	focus_mode = Control.FOCUS_ALL
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())
	pressed.connect(func() -> void: open_view.emit(ViewSwitcher.BASE, BaseSubTabs.ENERGY))


func _ready() -> void:
	HoverCard.attach(self, "FRAME_POWER_ALARM_HINT")


## Shows the alarm of [param state], or hides.
func show_state(state: GameState) -> void:
	var alarm: StringName = PowerAlarm.of(state)
	visible = alarm != PowerAlarm.NONE
	if alarm != _alarm:
		_alarm = alarm
		queue_redraw()


## The alarm shown (PowerAlarm.NONE while hidden).
func get_alarm() -> StringName:
	return _alarm


func _draw() -> void:
	if _alarm == PowerAlarm.NONE:
		return
	if not on_ring:
		RefPaint.steel_plate(self, Rect2(Vector2.ZERO, size), false, true)
	RefPaint.lamp_on(self, Vector2(28, size.y * 0.5), 9.0, RefPaint.RED)
	var style: RefText = RefText.make(RefText.LABEL, 24, RefPaint.RED, 2.0)
	style.draw_soft(self, Vector2(48, size.y * 0.5 + 1), tr(LABELS[_alarm]), "lm")
	if has_focus(true):
		RefPaint.outline(self, Rect2(Vector2.ZERO, size).grow(2.0), RefPaint.AMBER_HI, 2.0)
