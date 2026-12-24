class_name GameLoader
extends Node
## Opens a saved game or a scenario from the main menu under the [LoadingScreen]: the game is
## made ready out of sight ([GameBehind]), then the screen clears to it. A game that cannot start
## goes back to the menu, which shows why. A new game goes through [OpeningFilm] instead.
## Bible: docs/bible/technical-architecture.md#signals-and-scenes

## The screen's canvas layer: over everything of the game, ViewWarmUp's cover included.
const LAYER: int = 125
## Seconds the screen takes to clear to the game.
const REVEAL_SECONDS: float = 0.4

## False in tests: nothing is loaded.
var loads: bool = true
var behind := GameBehind.new()
var screen := LoadingScreen.new()


func _init() -> void:
	name = &"GameLoader"
	add_child(behind)
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	add_child(layer)
	layer.add_child(screen)


func _ready() -> void:
	screen.theme = UiThemeBuilder.build(Settings.get_float(&"display", &"ui_scale"))
	SimClock.stop()
	if loads:
		_open()


## No key or click reaches the game before it can be seen.
func _input(event: InputEvent) -> void:
	if event.is_pressed():
		get_viewport().set_input_as_handled()


func _open() -> void:
	if not await behind.prepare():
		return
	await behind.reveal()
	set_process_input(false)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for node: Node in screen.find_children("*", "Control", true, false):
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var out: Tween = create_tween()
	out.tween_property(screen, "modulate:a", 0.0, REVEAL_SECONDS)
	out.tween_callback(queue_free)
