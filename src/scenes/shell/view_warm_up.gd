class_name ViewWarmUp
extends Node
## Draws the heavy 3D views once, out of sight, as the last part of loading a game: the Base
## cut-away and a Drone picture (DroneWarmUp, once a run). The graphics card prepares a view's
## materials the first time it draws them; done here, the first visit to the Base and the first
## flight do not stop for it. A black cover hides the wait and fades to the game. Does nothing
## without a renderer.
## Bible: docs/bible/technical-architecture.md#signals-and-scenes

## Everything was drawn; the cover clears and the node frees itself after this.
signal finished

## Frames the game draws before the views do: what is prepared in the very first frames, with
## the Gate hall still settling, is prepared again later.
const SETTLE_FRAMES: int = 2
## Seconds the cover takes to clear.
const FADE_SECONDS: float = 0.4
## The cover's canvas layer, over everything of the game.
const COVER_LAYER: int = 120

var _switcher: ViewSwitcher = null
var _state: GameState = null
var _cover := ColorRect.new()


## Warms up the views of [param switcher] for the game [param state], under [param shell].
static func attach(shell: Node, switcher: ViewSwitcher, state: GameState) -> void:
	if not DroneCamera.can_render():
		return
	var made := ViewWarmUp.new()
	made.name = &"ViewWarmUp"
	made._switcher = switcher
	made._state = state
	shell.add_child(made)


func _ready() -> void:
	_cover.color = Color.BLACK
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = COVER_LAYER
	layer.add_child(_cover)
	add_child(layer)
	_run()


## Draws the views once the game has settled, then clears the cover and frees itself.
func _run() -> void:
	for _frame: int in SETTLE_FRAMES:
		await get_tree().process_frame
	var host: BaseView3DHost = _base_host()
	if host != null:
		host.warm_up()
	if not DroneWarmUp.is_done():
		_add_drone_picture()
	await RenderingServer.frame_post_draw
	if host != null:
		host.end_warm_up()
	finished.emit()
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	await get_tree().process_frame
	var fade: Tween = create_tween()
	fade.tween_property(_cover, "color:a", 0.0, FADE_SECONDS)
	fade.tween_callback(queue_free)


func _base_host() -> BaseView3DHost:
	var base: GameView = _switcher.get_view(ViewSwitcher.BASE)
	if base == null:
		return null
	return base.get_node_or_null(^"View3DHost") as BaseView3DHost


func _add_drone_picture() -> void:
	var home: StringName = _state.galaxy.home().id
	var spec: DroneSetSpec = DroneWarmUp.spec_of(SceneNow.of(_state, home))
	if spec != null:
		add_child(DroneWarmUp.picture(spec))
