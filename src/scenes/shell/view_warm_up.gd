class_name ViewWarmUp
extends Node
## Draws the heavy views once, out of sight, as the last part of loading a game: the Base
## cut-away, a Drone picture (DroneWarmUp, once a run), the Ring's open horizon and the portal
## console with everything on it lit. The graphics card prepares a view's materials the first
## time it draws them; done here, the first visit to the Base, the first wormhole and the first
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
	var ring: RingLayer = _closed_ring()
	if ring != null:
		ring.open_amount = 1.0
	var console := PortalConsole.new()
	_cover.get_parent().add_child(console)
	_cover.get_parent().move_child(console, 0)
	light_console(console)
	await RenderingServer.frame_post_draw
	console.queue_free()
	if ring != null:
		ring.open_amount = 0.0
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


## The Gate's Ring while no wormhole is open; null when one is (it is drawn already).
func _closed_ring() -> RingLayer:
	var gate: GateStationView = _switcher.get_view(ViewSwitcher.GATE_ROOM) as GateStationView
	if gate == null or _state.gate.mode == GateState.RingMode.LOCKED:
		return null
	return gate.get_ring_layer()


## Lights all of [param console] (in the tree), as with a wormhole open and its gauge at its
## wildest.
static func light_console(console: PortalConsole) -> void:
	console.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	console.gauge.visible = true
	console.gauge.band = InstabilityRules.Band.CRITICAL
	console.gauge.snap()
	console.comms.fitted = true
	console.wormhole = true
	console.hang_from(_small_stage(console))
	console.get_model().snap()


## A camera in a small 3D world of its own under [param console], to draw its panel once.
static func _small_stage(console: PortalConsole) -> Camera3D:
	var stage: SubViewport = SubViewport.new()
	stage.own_world_3d = true
	stage.size = Vector2i(320, 180)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	console.add_child(stage)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 50.0
	stage.add_child(camera)
	return camera


func _add_drone_picture() -> void:
	var home: StringName = _state.galaxy.home().id
	var spec: DroneSetSpec = DroneWarmUp.spec_of(SceneNow.of(_state, home))
	if spec != null:
		add_child(DroneWarmUp.picture(spec))
