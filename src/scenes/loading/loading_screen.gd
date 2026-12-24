class_name LoadingScreen
extends Control
## The loading screen between the main menu and play: black, with a small gate whose lights run
## round it in the bottom right corner ([LoadingGate]) and a gameplay tip on its left
## ([LoadingTips]). A new game shows it before the opening film; [GameLoader] shows it for a save
## or a scenario.
## Bible: docs/bible/art-and-audio.md#ui-and-typography

## The gate's side, and the space round it, in pixels.
const GATE_SIZE: float = 150.0
const MARGIN: float = 56.0
const GAP: float = 32.0
## The widest a tip's line gets, and its letters' size before the interface scale.
const TIP_WIDTH: float = 1100.0
const TIP_SIZE: int = 28
## Seconds the gate and the tip take to go out.
const CLEAR_SECONDS: float = 0.25

## The tip shown last, so the next load shows another.
static var last_tip: StringName = &""

var gate := LoadingGate.new()
var tip := Label.new()


func _init() -> void:
	name = &"LoadingScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	_place(gate, MARGIN, GATE_SIZE)
	_place(tip, MARGIN + GATE_SIZE + GAP, TIP_WIDTH)
	tip.theme_type_variation = &"StencilLabel"
	tip.add_theme_color_override(&"font_color", UiPalette.TEXT)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func _ready() -> void:
	var ui_scale: float = Settings.get_float(&"display", &"ui_scale")
	tip.add_theme_font_size_override(&"font_size", roundi(TIP_SIZE * ui_scale))
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	last_tip = LoadingTips.pick(rng, last_tip)
	tip.text = lines_of(tr(last_tip))


## [param text] with each sentence on its own line, so no line ends on a stray word.
static func lines_of(text: String) -> String:
	return text.replace(". ", ".\n")


## Puts out the gate and the tip, then frees the screen; returns once it is gone.
func clear() -> void:
	var out: Tween = create_tween().set_parallel()
	out.tween_property(gate, "modulate:a", 0.0, CLEAR_SECONDS)
	out.tween_property(tip, "modulate:a", 0.0, CLEAR_SECONDS)
	await out.finished
	queue_free()


## Puts [param part], [param width] wide, in the bottom right corner, [param right] pixels in.
func _place(part: Control, right: float, width: float) -> void:
	part.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	part.offset_right = -right
	part.offset_left = -right - width
	part.offset_bottom = -MARGIN
	part.offset_top = -MARGIN - GATE_SIZE
	add_child(part)
