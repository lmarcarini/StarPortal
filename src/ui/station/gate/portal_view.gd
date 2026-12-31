class_name PortalView
extends Control
## The portal view: with a wormhole open, the camera closes in on the Ring and the screen shows
## only what can be done through it. The send rail's keys, larger (send or hail the team, the
## Drone, hail the world), CLOSE (the wormhole shuts) and LEAVE OPEN (back to the station, the
## wormhole still open). A plate at the top names the world and shows the open time left. Time
## stands still the whole time the view is up (the clock hold [constant HOLD]); leaving returns
## it to the player's mode and speed. A dial that locks leads straight here, and clicking the
## open Ring (PortalHotspot) comes back. The view closes by itself when the wormhole closes.
## While a team walks through, the keys wait. A passage may leave the wormhole too unstable to
## last (InstabilityRules): the plate says so, and COLLAPSE_SECONDS after the passage has been seen
## to its end (the Drone home and its screen closed, the last of the team through) the wormhole
## closes, though time stands still.
## In the 3D hall the keys give way to the portal console (GateDeskLayer: comms, mission, the
## horizon cut-off and the drone bay along the bottom), the mission sheet sits above it and
## LEAVE OPEN is a bare back arrow in the top left corner; gameplay/gate_action_rail brings the
## keys back.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal view)

## The view closed (LEAVE OPEN, CLOSE, Esc, or the wormhole closing).
signal closed
## SEND TEAM was pressed: the mission sheet should open.
signal team_requested

## The clock hold while the view is up.
const HOLD: StringName = &"portal_view"
## Seconds the camera takes to close in, and to pull back.
const ZOOM_SECONDS: float = 0.7
## Seconds a collapsing wormhole holds after the passage that brought it down.
const COLLAPSE_SECONDS: float = 2.0
## How far the camera moves towards the Ring (share of the way), how far it drops, and the
## zoom of the flat plate when the station is not 3D.
const ZOOM_SHARE: float = 0.34
const ZOOM_DROP: float = 0.25
const PLATE_ZOOM: float = 1.35
## Key bar: the rail's keys and CLOSE and LEAVE OPEN, centred near the bottom.
const BAR_BOTTOM: float = 56.0
const BUTTON_SIZE: Vector2 = Vector2(132, 124)
const CLOSE_SIZE: Vector2 = Vector2(240, 124)
const GAP: float = 16.0
## The world plate at the top.
const PLATE: Vector2 = Vector2(560, 92)
## The mission sheet in the view: its scale, gap from the right edge and top.
const SHEET_SCALE: float = 1.4
const SHEET_MARGIN: float = 32.0
const SHEET_TOP: float = 136.0
## Over the console the sheet starts higher, beside the plate, and may shrink to SHEET_LEAST.
const SHEET_HIGH: float = 24.0
const SHEET_LEAST: float = 0.85
## LEAVE OPEN in the top left corner when the console is up: its gap from the edges and its
## size (a back arrow only, no label).
const CORNER: float = 32.0
const BACK_SIZE: Vector2 = Vector2(64, 64)

## True while something sent through is still to be seen (the Drone's screen, a team on the ramp).
## Set by the Gate station.
var passage_shown: Callable = Callable()

## True while an incoming call plays in the view (IncomingWatch): only the Shutter answers.
var calling: bool = false
## True while a dial that failed is shown in the view (DialFailureShow): nothing can be pressed.
var failing: bool = false
## What came of the call, or why the dial failed, in place of the world plate's line (a
## translation key); "" for none.
var call_line: String = ""

var _simulation: Simulation = null
var _station: StationScene = null
var _rail: SendRail = SendRail.new()
var _close: BigKey = BigKey.new()
var _leave: IconKey = IconKey.new()
var _desk: GateDeskLayer = GateDeskLayer.new()
var _busy: Callable = Callable()
var _holding: bool = false
var _collapse: float = 0.0
var _zoom: Tween = null
var _camera_from: Transform3D = Transform3D.IDENTITY


func _ready() -> void:
	add_to_group(Wire.COVER_GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 4
	_rail.name = "PortalRail"
	_rail.team_opens_sheet = true
	_rail.shows_stand_by = false
	_rail.team_requested.connect(team_requested.emit)
	add_child(_rail)
	_close.name = "ClosePortal"
	_close.text = "HW_KEY_CLOSE"
	_close.key_style = BigKey.KeyStyle.HAZARD
	_close.label_size = 40
	_close.activated.connect(close_wormhole)
	HoverCard.attach(_close, "PORTAL_HELP_CLOSE")
	add_child(_close)
	_leave.name = "LeaveOpen"
	_leave.icon_id = &"prev"
	_leave.look = IconKey.Look.DISC
	_leave.label = "PORTAL_LEAVE_OPEN"
	_leave.set_help("PORTAL_HELP_LEAVE")
	_leave.pressed.connect(leave)
	add_child(_leave)
	_desk.name = "GateDeskLayer"
	_desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_desk.breaker_pulled.connect(close_wormhole)
	add_child(_desk)
	move_child(_desk, 0)
	visible = false
	resized.connect(_layout)


## Reads [param simulation], over [param station] (the Gate hall). [param busy] is true while
## people still walk the ramp (the keys wait). A clock hold of the view kept in a save is let go.
func setup(simulation: Simulation, station: StationScene, busy: Callable = Callable()) -> void:
	if visible:
		leave()
	_simulation = simulation
	_station = station
	_busy = busy
	_rail.setup(simulation)
	_desk.setup(simulation, station, _rail)
	if simulation.state.clock.holds.has(HOLD):
		_release_clock(true)


## Opens the view (only while a wormhole is open): holds the clock and closes in on the Ring.
func open() -> void:
	if _simulation == null or visible or not can_open():
		return
	_collapse = 0.0
	show()
	if not _holding:
		_holding = true
		_hold_clock()
	_station.z_index = z_index
	_zoom_to(true)
	_refresh()
	_layout()
	_take_focus.call_deferred()


## Where the mission sheet of design size [param sheet] goes in a view of [param view_size]:
## enlarged by SHEET_SCALE (less if the view is short), against the right edge under the plate.
## With [param bottom] above zero it starts at SHEET_HIGH and ends there, above the console.
static func sheet_rect(view_size: Vector2, sheet: Vector2, bottom: float = 0.0) -> Rect2:
	var top: float = SHEET_TOP if bottom <= 0.0 else SHEET_HIGH
	var end: float = view_size.y - SHEET_MARGIN if bottom <= 0.0 else bottom
	var least: float = 1.0 if bottom <= 0.0 else SHEET_LEAST
	var factor: float = clampf((end - top) / sheet.y, least, SHEET_SCALE)
	var shown: Vector2 = sheet * factor
	return Rect2(Vector2(view_size.x - SHEET_MARGIN - shown.x, top), shown)


## Where the mission sheet goes in this view: above the console when it is up.
func sheet_place(sheet: Vector2) -> Rect2:
	var bottom: float = 0.0
	if uses_desk():
		bottom = _desk.get_console().top_y() - SHEET_MARGIN * 0.5
	return sheet_rect(size, sheet, bottom)


## True when the view can open: a wormhole is open or dials in, or a failed dial is shown.
func can_open() -> bool:
	if _simulation == null:
		return false
	return calling or failing or _simulation.state.gate.mode == GateState.RingMode.LOCKED


## Leaves the view; the wormhole stays as it is and time runs again as the player had it.
func leave() -> void:
	if not visible:
		return
	hide()
	_station.z_index = 0
	_zoom_to(false)
	if _holding:
		_holding = false
		_release_clock(false)
	closed.emit()


## CLOSE: shuts the wormhole, then leaves the view. While a call plays it moves the Shutter.
func close_wormhole() -> void:
	if calling:
		_desk.toggle_shutter()
		return
	if _simulation == null or is_busy():
		return
	_simulation.submit(CloseWormholeCommand.new())
	leave()


## True while the keys wait: a call or a failed dial playing, people walking the ramp, or the
## wormhole collapsing.
func is_busy() -> bool:
	if calling or failing:
		return true
	if _simulation != null and InstabilityRules.is_collapsing(_simulation.state):
		return true
	return _is_floor_busy()


## Brings a collapsing wormhole down [constant COLLAPSE_SECONDS] after its last passage has been
## seen ([param delta] seconds on). Does nothing to a wormhole that holds.
func advance_collapse(delta: float) -> void:
	if _simulation == null or not InstabilityRules.is_collapsing(_simulation.state):
		_collapse = 0.0
		return
	if _is_floor_busy() or (passage_shown.is_valid() and passage_shown.call() == true):
		return
	_collapse += delta
	if _collapse >= COLLAPSE_SECONDS:
		_simulation.submit(CollapseWormholeCommand.new())


func _is_floor_busy() -> bool:
	if not _busy.is_valid():
		return false
	var busy: bool = _busy.call()
	return busy


## True when the portal console stands in for the keys: the hall is 3D and the rail setting is off.
func uses_desk() -> bool:
	if not _desk.has_hall():
		return false
	return not Settings.get_bool(&"gameplay", &"gate_action_rail")


## The portal console layer (its bays).
func get_desk_layer() -> GateDeskLayer:
	return _desk


## True while the view holds the clock.
func is_holding_clock() -> bool:
	return _holding


## The rail of keys in the view.
func get_rail() -> SendRail:
	return _rail


## The CLOSE key.
func get_close_key() -> BigKey:
	return _close


## The LEAVE OPEN key.
func get_leave_key() -> IconKey:
	return _leave


func _process(delta: float) -> void:
	if not visible:
		return
	advance_collapse(delta)
	if not can_open():
		leave()
		return
	_refresh()
	queue_redraw()


func _refresh() -> void:
	var waiting: bool = is_busy()
	_rail.process_mode = PROCESS_MODE_DISABLED if waiting else PROCESS_MODE_INHERIT
	_rail.modulate.a = 0.45 if waiting else 1.0
	_close.disabled = waiting and not (calling and _desk.can_move_shutter())
	_close.hold_to_confirm = MainKeyRules.close_needs_confirm(_simulation.state)
	_close.text = _desk.shutter_label() if calling else "HW_KEY_CLOSE"
	_leave.disabled = waiting
	var desk: bool = uses_desk()
	if desk != _desk.visible:
		_layout.call_deferred()
	_rail.headless = desk
	_close.visible = not desk
	_desk.visible = desk
	var held: bool = waiting and not calling
	_desk.process_mode = PROCESS_MODE_DISABLED if held else PROCESS_MODE_INHERIT
	_desk.get_console().asleep = _is_floor_busy()
	_desk.refresh_gauge()


## Takes the focus off the station behind (its key's help card would show over the view) and
## puts it on LEAVE OPEN for keyboard and gamepad, without showing LEAVE OPEN's card.
func _take_focus() -> void:
	if not visible:
		return
	if calling and _desk.get_console().shutter.fitted and uses_desk():
		_desk.get_console().shutter.grab_focus()
		return
	_leave.grab_focus()
	var card: HoverCard = _leave.find_child("HoverCard", false, false) as HoverCard
	if card != null:
		card.hide()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or is_busy():
		return
	if event.is_action_pressed(&"ui_cancel"):
		leave()
		get_viewport().set_input_as_handled()


func _layout() -> void:
	if not is_node_ready():
		return
	_rail.reset_size()
	for id: StringName in SendRailRules.KEYS:
		_rail.get_key(id).custom_minimum_size = BUTTON_SIZE
	_rail.reset_size()
	var width: float = _rail.size.x + GAP * 2.0 + CLOSE_SIZE.x + GAP + BUTTON_SIZE.x
	var top: float = size.y - BAR_BOTTOM - BUTTON_SIZE.y
	var left: float = (size.x - width) * 0.5
	_rail.position = Vector2(left, top)
	_close.position = Vector2(left + _rail.size.x + GAP * 2.0, top)
	_close.size = CLOSE_SIZE
	_leave.position = Vector2(_close.position.x + CLOSE_SIZE.x + GAP, top)
	_leave.size = BUTTON_SIZE
	_leave.custom_minimum_size = BUTTON_SIZE
	_leave.label = "PORTAL_LEAVE_OPEN"
	if uses_desk():
		_leave.label = ""
		_leave.position = Vector2(CORNER, CORNER)
		_leave.custom_minimum_size = BACK_SIZE
		_leave.size = BACK_SIZE


func _draw() -> void:
	if _simulation == null:
		return
	var bar: Rect2 = Rect2(0, size.y - BAR_BOTTOM - BUTTON_SIZE.y - 28.0, size.x, 400.0)
	RingPaint.fade(self, Rect2(0, 0, size.x, 170.0), 0.75, 0.0)
	if not uses_desk():
		draw_rect(bar, Color(0, 0, 0, 0.35))
	var plate: Rect2 = Rect2(CORNER + BACK_SIZE.x + 8.0, 18.0, PLATE.x, PLATE.y)
	PortalViewText.draw_plate(self, plate, _simulation.state, call_line)


func _zoom_to(closer: bool) -> void:
	if _station == null:
		return
	if _zoom != null and _zoom.is_valid():
		_zoom.kill()
	_zoom = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var station_3d: Station3D = _station.get_3d()
	var seconds: float = ZOOM_SECONDS if is_inside_tree() else 0.0
	if station_3d == null:
		_station.pivot_offset = _station.anchor(&"ring_inner")
		var scale_to: float = PLATE_ZOOM if closer else 1.0
		_zoom.tween_property(_station, "scale", Vector2(scale_to, scale_to), seconds)
		return
	var camera: Camera3D = station_3d.get_camera()
	if closer:
		_camera_from = camera.transform
	var to: Transform3D = _camera_from
	if closer:
		to = PortalViewText.closer(_camera_from, _station.get_def(), ZOOM_SHARE, ZOOM_DROP)
	_zoom.tween_property(camera, "transform", to, seconds)


func _hold_clock() -> void:
	if SimClock.simulation == _simulation:
		SimClock.hold(HOLD)
	else:
		TimeControl.add_hold(_simulation.state.clock, HOLD)


func _release_clock(always: bool) -> void:
	if SimClock.simulation == _simulation:
		SimClock.release(HOLD)
	elif always or _simulation.state.clock.holds.has(HOLD):
		TimeControl.release_hold(_simulation.state.clock, HOLD)
