class_name OpeningFilm
extends Control
## The opening video of a new game: in 1958 miners at Gallow dig the Ring out of the salt, and
## today it stands in Site CAIRN. The main menu opens it on New game. The game is made ready
## behind it first ([GameBehind]), so when it ends, or when the player skips it, the game is
## there. The first key, click or button only shows how to skip, so a stray press does not cost
## the player the film; the second skips it.
## Bible: docs/bible/art-and-audio.md#drone-feed-and-cutscenes

## The film ended or was skipped (once).
signal finished

const VIDEO: String = "res://video/opening.ogv"
## Seconds the skip hint stays up, and a second press skips.
const HINT_SECONDS: float = 3.0
## Seconds the last black takes to clear to the game.
const REVEAL_SECONDS: float = 0.5
## The film's canvas layer: over everything of the game, its loading cover included.
const LAYER: int = 125
const _SHADER: String = "res://src/scenes/opening/opening_film.gdshader"
const _SIZE: Vector2 = Vector2(16.0, 9.0)

## False in tests: no game is made ready, the end only emits [signal finished], and the scene
## stays.
var changes_scene: bool = true
## The video.
var player := VideoStreamPlayer.new()
## The words over it.
var caption := Label.new()
var title := Label.new()
var hint := Label.new()

## The game under the film.
var behind := GameBehind.new()

var _screen := Control.new()
var _hint_left: float = 0.0
var _done: bool = false


func _init() -> void:
	name = &"OpeningFilm"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(behind)
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	add_child(layer)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_screen)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(black)
	var frame := AspectRatioContainer.new()
	frame.ratio = _SIZE.aspect()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(frame)
	player.expand = true
	var look := ShaderMaterial.new()
	look.shader = load(_SHADER) as Shader
	player.material = look
	player.bus = AudioBuses.EFFECTS
	player.finished.connect(finish)
	frame.add_child(player)
	_add_label(caption, &"StencilLabel", 34, Control.PRESET_BOTTOM_LEFT)
	caption.offset_left = 96.0
	caption.offset_top = -148.0
	_add_label(title, &"StencilLabel", 110, Control.PRESET_FULL_RECT)
	title.text = OpeningCues.TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_add_label(hint, &"StencilLabel", 24, Control.PRESET_BOTTOM_RIGHT)
	hint.text = &"OPENING_SKIP"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.offset_right = -96.0
	hint.offset_top = -140.0


func _ready() -> void:
	_screen.theme = UiThemeBuilder.build(Settings.get_float(&"display", &"ui_scale"))
	var grain := ScreenGrain.new()
	grain.layer = LAYER + 1
	add_child(grain)
	SimClock.stop()
	show_at(0.0)
	hint.modulate.a = 0.0
	set_process(false)
	if changes_scene:
		var loading := LoadingScreen.new()
		_screen.add_child(loading)
		if not await behind.prepare():
			return
		await loading.clear()
	_play()


func _play() -> void:
	player.stream = load(VIDEO) as VideoStream
	if player.stream == null:
		push_warning("OpeningFilm: no video at %s" % VIDEO)
		finish.call_deferred()
		return
	set_process(true)
	player.play()


func _process(delta: float) -> void:
	_hint_left = maxf(_hint_left - delta, 0.0)
	hint.modulate.a = clampf(_hint_left / 0.4, 0.0, 1.0)
	show_at(player.stream_position)


func _input(event: InputEvent) -> void:
	if not _is_press(event):
		return
	get_viewport().set_input_as_handled()
	if player.is_playing():
		press()


## A press of any key, click or button: shows the skip hint, or skips while the hint is up.
func press() -> void:
	if _hint_left > 0.0:
		finish()
		return
	_hint_left = HINT_SECONDS


## True while the hint is up, when one more press skips.
func is_hint_up() -> bool:
	return _hint_left > 0.0


## Shows the words that belong at [param time] seconds.
func show_at(time: float) -> void:
	var key: StringName = OpeningCues.caption_at(time)
	if key != &"":
		caption.text = key
		caption.modulate.a = OpeningCues.alpha_in(OpeningCues.CAPTIONS[key], time)
	caption.visible = key != &""
	title.modulate.a = OpeningCues.alpha_in(OpeningCues.TITLE_SPAN, time)


## Ends the film and starts the game, once.
func finish() -> void:
	if _done:
		return
	_done = true
	player.stop()
	set_process(false)
	caption.visible = false
	title.modulate.a = 0.0
	hint.modulate.a = 0.0
	finished.emit()
	if changes_scene:
		_show_game()


## Clears the last black to the game behind and frees the film.
func _show_game() -> void:
	player.visible = false
	await behind.reveal()
	set_process_input(false)
	for node: Node in _screen.find_children("*", "Control", true, false):
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var clear: Tween = create_tween()
	clear.tween_property(_screen, "modulate:a", 0.0, REVEAL_SECONDS)
	clear.tween_callback(queue_free)


## True for a fresh press that may skip; the menu's own click or key, let go, is not one.
static func _is_press(event: InputEvent) -> bool:
	if event is InputEventMouseMotion or event.is_echo():
		return false
	var stick: InputEventJoypadMotion = event as InputEventJoypadMotion
	return stick == null and event.is_pressed()


func _add_label(label: Label, variation: StringName, size_px: int, place: LayoutPreset) -> void:
	label.theme_type_variation = variation
	label.add_theme_font_size_override(&"font_size", size_px)
	label.add_theme_color_override(&"font_color", Color(0.93, 0.89, 0.80))
	label.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	label.add_theme_constant_override(&"shadow_offset_y", 2)
	label.set_anchors_and_offsets_preset(place)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(label)
