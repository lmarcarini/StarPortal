class_name MenuSplash
extends CanvasLayer
## The splash over the main menu when the game is started: black, the Ring with light running
## round its lamps ([LoadingGate]) and the title. The window opens on a still of the same picture
## (application/boot_splash, drawn from this by tools/gate/render_splash.gd), so the two look like
## one screen. It clears once the menu's world is ready, after [constant MOST] seconds in any
## case, or at a press. Shown once a run, never without a renderer.
## Bible: docs/bible/art-and-audio.md#ui-and-typography

## The gate's side, the title's letters and the space between, in pixels of the 1080p picture.
## The interface scale does not change them: they must match the still.
const GATE_SIZE: float = 384.0
const TITLE_SIZE: int = 84
const GAP: float = 40.0
## Seconds it stays at least, so it never only flashes, and at most.
const LEAST: float = 1.0
const MOST: float = 3.0
## Seconds it takes to clear to the menu.
const CLEAR_SECONDS: float = 0.5
## The layer: over the whole menu.
const LAYER: int = 100

## True once it was shown in this run.
static var was_shown: bool = false

var gate := LoadingGate.new()
var title := Label.new()

var _screen := Control.new()
var _age: float = 0.0
## The clock at the last frame, in milliseconds.
var _seen_ms: int = 0
var _ready_to_clear: bool = false
var _clearing: bool = false


func _init() -> void:
	name = &"MenuSplash"
	layer = LAYER
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(black)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(middle)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", roundi(GAP))
	middle.add_child(column)
	gate.custom_minimum_size = Vector2.ONE * GATE_SIZE
	gate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(gate)
	title.text = &"MENU_TITLE"
	title.theme_type_variation = &"StencilLabel"
	title.add_theme_font_size_override(&"font_size", TITLE_SIZE)
	title.add_theme_color_override(&"font_color", UiPalette.TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)


func _ready() -> void:
	_screen.theme = UiThemeBuilder.build(1.0)
	_seen_ms = Time.get_ticks_msec()


## Puts the splash over [param menu] when the game was just started; null when it is not shown.
static func open_over(menu: Node) -> MenuSplash:
	if was_shown or DisplayServer.get_name() == "headless":
		return null
	was_shown = true
	var made := MenuSplash.new()
	menu.add_child(made)
	return made


## The menu behind is ready: clears as soon as [constant LEAST] is over.
func let_go() -> void:
	_ready_to_clear = true


## True once it clears, or has begun to.
func is_clearing() -> bool:
	return _clearing


## Counts real time: the engine shortens the delta of a long frame, and loading has long frames.
func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	advance((now - _seen_ms) / 1000.0)
	_seen_ms = now


## Moves its time on by [param delta] seconds.
func advance(delta: float) -> void:
	_age += delta
	if _age >= MOST or (_ready_to_clear and _age >= LEAST):
		clear()


## A press of any key, click or button goes to the menu at once, and does nothing there.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventJoypadMotion:
		return
	if not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	clear()


## Fades to the menu and frees the splash, once.
func clear() -> void:
	if _clearing:
		return
	_clearing = true
	set_process(false)
	set_process_input(false)
	for node: Node in find_children("*", "Control", true, false):
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var out: Tween = create_tween()
	out.tween_property(_screen, "modulate:a", 0.0, CLEAR_SECONDS)
	out.tween_callback(queue_free)
