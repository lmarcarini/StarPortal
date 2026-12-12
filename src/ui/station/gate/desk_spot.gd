class_name DeskSpot
extends Control
## One instrument of the gate desk as something to click (GateDeskLayer places it over the part):
## no face of its own, only brackets at its corners while it is under the pointer or has
## keyboard or gamepad focus, and its hover card (the instrument's name or the reason it is
## off). A spot that is UNAVAILABLE or USED still shows its card but does nothing.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The gate desk)

## The spot was clicked or accepted while it could act.
signal pressed

## The brackets' colour, lit and quiet.
const LIT: Color = Color8(255, 214, 120)
const QUIET: Color = Color(1, 1, 1, 0.35)
## Bracket arm length and width.
const ARM: float = 16.0
const WIDTH: float = 3.0

## IconKey.KeyState value: what the instrument can do now.
var state: int = IconKey.KeyState.READY

var _card: HoverCard = null
var _hot: bool = false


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


## True when a press acts: the instrument is READY or ACTIVE.
func can_act() -> bool:
	return state == IconKey.KeyState.READY or state == IconKey.KeyState.ACTIVE


## Presses the spot as a click would.
func press() -> void:
	if visible and can_act():
		pressed.emit()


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
	if not (_hot or has_focus()):
		return
	var colour: Color = LIT if can_act() else QUIET
	var r: Rect2 = Rect2(Vector2.ZERO, size)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at: Vector2 = r.position + r.size * corner
		var out: Vector2 = Vector2(1.0 - 2.0 * corner.x, 1.0 - 2.0 * corner.y)
		draw_line(at, at + Vector2(out.x * ARM, 0), colour, WIDTH)
		draw_line(at, at + Vector2(0, out.y * ARM), colour, WIDTH)
