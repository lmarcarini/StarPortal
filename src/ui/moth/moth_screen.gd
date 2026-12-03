class_name MothScreen
extends PanelContainer
## The Drone's flight screen, a mode over the Gate Room (the top bar stays), on the MOTH scan
## screen's frame (M11-04; M11-05 rebuilds it with the photo and the readings by module): the
## camcorder still (MothFrame) generated from the world scene as it stands now, the REC time and
## the minutes to landing. It shows while the Drone is out and hides when it lands; a loss shows
## "SIGNAL LOST" with the reason and a Close button until the player closes it. Nothing here
## changes state. It refreshes on every Drone event and tick, and when it is shown.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3); m3-beyond-the-ring.md
## section 7 (the scan screen)

## The screen opened or closed.
signal changed

## Phases: HIDDEN, LIVE (the Drone is out), LOST (the signal was lost; waits for Close).
enum Phase { HIDDEN, LIVE, LOST }

var _simulation: Simulation = null
var _phase: Phase = Phase.HIDDEN
var _lost_world: StringName = &""
var _lost_reason: StringName = &""
var _flown: int = 0

var _frame := MothFrame.new()
var _landing := Label.new()
var _close_button := Button.new()


func _init() -> void:
	add_to_group(Wire.COVER_GROUP)
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	add_child(row)
	_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_frame)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(200.0, 0.0)
	_landing.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_landing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_landing)
	_close_button.text = &"MOTH_CLOSE"
	column.add_child(_close_button)
	row.add_child(column)
	_close_button.pressed.connect(close)


func _enter_tree() -> void:
	for event: Signal in _events():
		event.connect(_on_event)
	EventBus.drone_lost.connect(_on_drone_lost)


func _exit_tree() -> void:
	for event: Signal in _events():
		event.disconnect(_on_event)
	EventBus.drone_lost.disconnect(_on_drone_lost)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible:
		refresh()
	elif what == NOTIFICATION_TRANSLATION_CHANGED:
		refresh()


## Connects the screen to [param simulation].
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	_phase = Phase.HIDDEN
	refresh()


## Reads the simulation again and shows the Drone out, the lost signal, or nothing.
func refresh() -> void:
	if _simulation == null:
		return
	var state: GameState = _simulation.state
	var was: Phase = _phase
	if state.probes.is_flight_out():
		_phase = Phase.LIVE
	elif _phase == Phase.LIVE:
		_phase = Phase.HIDDEN
	visible = _phase != Phase.HIDDEN
	if _phase == Phase.LIVE:
		_show_live(state)
	elif _phase == Phase.LOST:
		_show_lost(state)
	if was != _phase:
		changed.emit()


## Closes the SIGNAL LOST screen.
func close() -> void:
	if _phase != Phase.LOST:
		return
	_phase = Phase.HIDDEN
	visible = false
	changed.emit()


## Returns the phase.
func get_phase() -> Phase:
	return _phase


## True while the screen shows.
func is_open() -> bool:
	return _phase != Phase.HIDDEN


## Returns the control that should hold focus: Close.
func get_default_focus() -> Control:
	return _close_button


## Returns the camcorder still.
func get_frame() -> MothFrame:
	return _frame


## Returns the Close button of SIGNAL LOST.
func get_close_button() -> Button:
	return _close_button


## Returns the minutes-to-landing line.
func get_landing_text() -> String:
	return _landing.text


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	close()


func _show_live(state: GameState) -> void:
	var flight: DroneFlight = state.probes.flight
	var total: int = DroneRules.flight_ticks(DroneRules.fitted(state))
	_flown = maxi(0, total - flight.ticks_left)
	_landing.text = MothText.landing_in(flight.ticks_left)
	_close_button.visible = false
	var header: String = (
		"%s   %s" % [MothText.rec(_flown), MothText.world_name(state, flight.world_id)]
	)
	var caption: String = GateRoomFormat.translate(&"DRONE_IN_FLIGHT")
	var scene: WorldScene = SceneNow.of(state, flight.world_id)
	if scene == null:
		_frame.show_lost(header, "", "")
	else:
		_frame.show_frame(MothFrameRules.params_for(scene), header, caption)
	_lost_world = flight.world_id


func _show_lost(state: GameState) -> void:
	_landing.text = ""
	_close_button.visible = true
	var header: String = "%s   %s" % [MothText.rec(_flown), MothText.world_name(state, _lost_world)]
	_frame.show_lost(
		header, GateRoomFormat.translate(&"MOTH_SIGNAL_LOST"), MothText.loss_reason(_lost_reason)
	)


func _events() -> Array[Signal]:
	return [EventBus.tick_advanced, EventBus.drone_launched, EventBus.drone_landed]


func _on_event(..._args: Array) -> void:
	refresh()


func _on_drone_lost(world_id: StringName, reason: StringName) -> void:
	_lost_world = world_id
	_lost_reason = reason
	_phase = Phase.LOST
	refresh()
	changed.emit()
