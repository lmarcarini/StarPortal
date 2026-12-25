class_name HoldButton
extends Button
## A button that must be held for [constant HOLD_SECONDS] before it confirms, so a stray press
## never triggers a costly action. Works with the mouse, the keyboard and the gamepad: all of
## them reach it as button_down / button_up (the accept action presses a focused button), and
## a thin bar along the bottom shows the progress, so the hold reads without colour. Releasing
## early, losing focus or becoming disabled cancels the hold; after confirming, the button must
## be released and pressed again. Real time, not game time: holding works while paused.
## Bible: game-design.md#difficulty-and-accessibility (hold-to-confirm)

## Posted once when the hold reaches [constant HOLD_SECONDS].
signal confirmed

## Seconds the button must be held. A constant for now; a setting later.
const HOLD_SECONDS: float = 0.6
const _BAR_HEIGHT: float = 4.0

## Draws as the interface reference's steel key with the first words of its text (the
## full text is the hover tooltip) and the hold as an amber bar (M6-02).
var ref_look: bool = false:
	set(value):
		ref_look = value
		if value:
			RefKeyLook.clear_boxes(self)
			add_theme_color_override(&"font_color", Color(0, 0, 0, 0))
			add_theme_color_override(&"font_disabled_color", Color(0, 0, 0, 0))
			add_theme_color_override(&"font_hover_color", Color(0, 0, 0, 0))
			add_theme_color_override(&"font_focus_color", Color(0, 0, 0, 0))
		queue_redraw()

## With [member ref_look]: a red key with this icon in place of the words, which show on a card
## while it is pointed at or has focus. For what destroys something.
var danger_icon: StringName = &"":
	set(value):
		danger_icon = value
		clip_text = not value.is_empty()
		queue_redraw()

var _card: HoverCard = null
var _held_seconds: float = 0.0
var _is_holding: bool = false


func _ready() -> void:
	button_down.connect(begin_hold)
	button_up.connect(cancel_hold)
	focus_exited.connect(cancel_hold)
	set_process(false)


func _process(delta: float) -> void:
	advance(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED:
		cancel_hold()


func _draw() -> void:
	if ref_look:
		_draw_ref()
		return
	var width: float = size.x * get_progress()
	if width <= 0.0:
		return
	var color: Color = get_theme_color(&"font_color", &"Button")
	draw_rect(Rect2(0.0, size.y - _BAR_HEIGHT, width, _BAR_HEIGHT), color)


## Starts a hold. Does nothing while disabled.
func begin_hold() -> void:
	if disabled:
		return
	_held_seconds = 0.0
	_is_holding = true
	set_process(true)
	queue_redraw()


## Drops the hold in progress without confirming.
func cancel_hold() -> void:
	_held_seconds = 0.0
	_is_holding = false
	set_process(false)
	queue_redraw()


## Adds [param delta] seconds to the hold in progress and confirms when it is long enough.
## Called every frame by the button itself; tests call it to skip real waiting.
func advance(delta: float) -> void:
	if not _is_holding:
		return
	_held_seconds += delta
	if _held_seconds < HOLD_SECONDS:
		queue_redraw()
		return
	cancel_hold()
	confirmed.emit()


## Returns the hold's progress from 0.0 to 1.0.
func get_progress() -> float:
	return clampf(_held_seconds / HOLD_SECONDS, 0.0, 1.0)


## True while a hold is in progress.
func is_holding() -> bool:
	return _is_holding


func _draw_ref() -> void:
	if not danger_icon.is_empty():
		_draw_danger()
		return
	if _card != null:
		_card.is_quiet = true
	tooltip_text = text
	var style: RefPaint.KeyStyle = RefPaint.KeyStyle.OFF if disabled else RefPaint.KeyStyle.STEEL
	var ink: Color = RefPaint.key(self, Rect2(Vector2.ZERO, size), style)
	var word: String = text.get_slice(" (", 0).get_slice(":", 0).to_upper()
	RefText.make(RefText.LABEL, 18, ink, 3.0).draw(self, size * 0.5 + Vector2(0, 2), word, "mm")
	var width: float = (size.x - 12.0) * get_progress()
	if width > 0.0:
		draw_rect(Rect2(6.0, size.y - 8.0, width, 4.0), RefPaint.AMBER)
	if has_focus(true):
		RefPaint.outline(self, Rect2(Vector2.ZERO, size).grow(3.0), RefPaint.AMBER_HI, 2.0)


func _draw_danger() -> void:
	tooltip_text = ""
	if _card == null:
		_card = HoverCard.attach(self, text)
	_card.is_quiet = false
	_card.set_text(text)
	var box: StyleBoxFlat = StyleBoxFlat.new()
	var low: Color = Color8(150, 30, 22) if not is_hovered() else Color8(196, 44, 32)
	box.bg_color = Color8(58, 44, 40) if disabled else low
	box.border_color = Color8(96, 74, 66) if disabled else Color8(255, 118, 96)
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	var filled: float = size.y * get_progress()
	draw_rect(Rect2(3, size.y - filled, size.x - 6.0, filled), Color8(255, 150, 60, 190))
	var side: float = minf(size.x, size.y) * 0.62
	var ink: Color = Color8(150, 128, 118) if disabled else Color8(255, 238, 226)
	RefIcons.draw(
		self, danger_icon, Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side)), ink
	)
	if has_focus(true):
		RefPaint.outline(self, Rect2(Vector2.ZERO, size).grow(3.0), RefPaint.AMBER_HI, 2.0)
