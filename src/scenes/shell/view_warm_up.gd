class_name ViewWarmUp
extends Node
## Draws the heavy views once, out of sight, as the last part of loading a game: the Base
## cut-away, a Drone picture (DroneWarmUp, once a run), the Ring's open horizon, the portal
## console with everything on it lit and the Office's desk. The graphics card prepares a view's
## materials the first time it draws them, people included (PeopleWarmUp); done here, the first
## visit to the Base or the Office, the first wormhole and the first flight do not stop for it. A
## black cover hides the wait and fades to the game. Does nothing without a renderer.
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


## Draws the views once the game has settled, each in small steps ([StepDrawing]) so the loading
## screen over them keeps moving, then clears the cover and frees itself.
func _run() -> void:
	var hall: StepDrawing = _hold_hall()
	for _frame: int in SETTLE_FRAMES:
		await get_tree().process_frame
	await PeopleWarmUp.prepare(get_tree())
	if hall != null:
		await _draw_hall(hall)
	await _draw_base()
	if not DroneWarmUp.is_done():
		await _draw_drone_picture()
	await _draw_console()
	await _draw_desk()
	await PeopleWarmUp.photograph(_state.staff.people, get_tree())
	if hall != null:
		hall.release()
	finished.emit()
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	await get_tree().process_frame
	var fade: Tween = create_tween()
	fade.tween_property(_cover, "color:a", 0.0, FADE_SECONDS)
	fade.tween_callback(queue_free)


## Stops the Gate hall before its first frame; null when the Gate has no 3D hall.
func _hold_hall() -> StepDrawing:
	var gate: GateStationView = _switcher.get_view(ViewSwitcher.GATE_ROOM) as GateStationView
	var hall: Station3D = null if gate == null else gate.get_station().get_3d()
	return null if hall == null else StepDrawing.hold(hall.get_viewport_3d())


## The Gate hall as it stands, then again with the Ring's horizon open: its light on the hall
## makes the graphics card prepare every material once more.
func _draw_hall(hall: StepDrawing) -> void:
	var people: Node3D = await _people_on_ramp()
	await hall.draw()
	var ring: RingLayer = _closed_ring()
	if ring != null:
		await hall.draw(func() -> void: ring.open_amount = 1.0)
		ring.open_amount = 0.0
	if people != null:
		people.queue_free()


## A woman, a man and two Ossar raiders on the ramp, where the first team will stand in the
## horizon's light; null with 3D people off.
func _people_on_ramp() -> Node3D:
	var gate: GateStationView = _switcher.get_view(ViewSwitcher.GATE_ROOM) as GateStationView
	var ramp := gate.get_station().get_3d().get_root().get_node_or_null(^"TeamOnRamp") as TeamOnRamp
	if ramp == null:
		return null
	return await PeopleWarmUp.stand_in(ramp, PersonLook.HALL, ramp.to_global(ramp.slot(0)), true)


func _draw_base() -> void:
	var host: BaseView3DHost = _base_host()
	var level: SubViewport = null if host == null else host.warm_up()
	if level != null:
		await _draw_with_people(level, level.get_camera_3d(), PersonLook.FAR)


func _draw_drone_picture() -> void:
	var home: StringName = _state.galaxy.home().id
	var spec: DroneSetSpec = DroneWarmUp.spec_of(SceneNow.of(_state, home))
	if spec == null:
		return
	await get_tree().process_frame
	var picture: SubViewport = DroneWarmUp.picture(spec)
	add_child(picture)
	var camera: Camera3D = DroneCamera.camera_of(picture)
	await _draw_with_people(DroneCamera.inner_of(picture), camera, PersonLook.HALL)
	picture.queue_free()


## The portal console, its lamps and its gauge lit.
func _draw_console() -> void:
	await get_tree().process_frame
	var console := PortalConsole.new()
	_cover.get_parent().add_child(console)
	_cover.get_parent().move_child(console, 0)
	await _draw_once(light_console(console))
	console.queue_free()


## The Office's desk with its sheets on it.
func _draw_desk() -> void:
	var office: OfficeView = _switcher.get_view(ViewSwitcher.OFFICE) as OfficeView
	if office == null:
		return
	await get_tree().process_frame
	office.desk.lay_sheets()
	await _draw_once(office.desk.stage.get_view())


## Draws [param viewport] once with two people of the level [param detail] before its camera.
func _draw_with_people(viewport: SubViewport, camera: Camera3D, detail: String) -> void:
	var people: Node3D = null
	if camera != null:
		var parent := camera.get_parent() as Node3D
		if parent != null:
			var place: Vector3 = PeopleWarmUp.floor_before(camera)
			people = await PeopleWarmUp.stand_in(parent, detail, place)
	await _draw_once(viewport)
	if people != null:
		people.queue_free()


func _draw_once(viewport: SubViewport) -> void:
	var steps: StepDrawing = StepDrawing.hold(viewport)
	await steps.draw()
	steps.release()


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
## wildest. Returns the small 3D picture its panel is drawn in.
static func light_console(console: PortalConsole) -> SubViewport:
	console.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	console.gauge.visible = true
	console.gauge.band = InstabilityRules.Band.CRITICAL
	console.gauge.snap()
	console.comms.fitted = true
	console.wormhole = true
	var camera: Camera3D = _small_stage(console)
	console.hang_from(camera)
	console.get_model().snap()
	return camera.get_parent() as SubViewport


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
