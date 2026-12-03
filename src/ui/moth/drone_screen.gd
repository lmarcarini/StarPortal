class_name DroneScreen
extends PanelContainer
## The Drone's flight screen (M11-05, on the MOTH scan screen's frame), a mode over the Gate
## Room below the top bar, which stays. While the Drone is out: the camcorder still (MothFrame)
## generated from the world scene as it stands now, the REC time and the minutes to landing.
## When it lands: the photo, with keys for its views (wide, sky, and each close look the
## Long-range flight took), the outcome said plainly (complete, or failed with part of the
## readings lost), and the READINGS grouped by module (DroneReadings). When it is lost: SIGNAL
## LOST with the reason; lost to the world, the photo still came through and the Camera's
## readings show. Close (or B) dismisses a landed or lost flight. Nothing here changes state. It
## refreshes on every Drone event and tick, and when it is shown.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3); m3-beyond-the-ring.md
## section 7 (the scan screen)

## The screen opened or closed.
signal changed

## Phases: HIDDEN, LIVE (the Drone is out), LANDED (back; its report waits for Close), LOST
## (the signal was lost; waits for Close).
enum Phase { HIDDEN, LIVE, LANDED, LOST }

## Width of the READINGS column.
const COLUMN_WIDTH: float = 360.0

## Font sizes of a group's title and of its lines.
const GROUP_TITLE_SIZE: int = 17
const LINE_SIZE: int = 14

var _simulation: Simulation = null
var _phase: Phase = Phase.HIDDEN
var _world: StringName = &""
var _outcome: int = DroneRules.Outcome.OK
var _reason: StringName = &""
var _read: Array[int] = []
var _fitted: Array[int] = []
var _flown: int = 0
var _view: MothFrameRules.View = MothFrameRules.View.WIDE
var _view_target: StringName = &""

var _frame := MothFrame.new()
var _views := HBoxContainer.new()
var _headline := Label.new()
var _readings := VBoxContainer.new()
var _landing := Label.new()
var _close_button := Button.new()


func _init() -> void:
	add_to_group(Wire.COVER_GROUP)
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_top = FrameLayout.REGIONS[&"top_bar"].size.y
	mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	add_child(row)
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(middle)
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_child(_frame)
	_views.add_theme_constant_override(&"separation", 8)
	middle.add_child(_views)
	_headline.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	middle.add_child(_headline)
	row.add_child(_build_column())
	_close_button.pressed.connect(close)


func _enter_tree() -> void:
	for event: Signal in [EventBus.tick_advanced, EventBus.drone_launched]:
		event.connect(_on_event)
	EventBus.drone_landed.connect(_on_drone_landed)
	EventBus.drone_lost.connect(_on_drone_lost)


func _exit_tree() -> void:
	for event: Signal in [EventBus.tick_advanced, EventBus.drone_launched]:
		event.disconnect(_on_event)
	EventBus.drone_landed.disconnect(_on_drone_landed)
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


## Reads the simulation again and shows the Drone out, its report, the lost signal, or nothing.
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
	match _phase:
		Phase.LIVE:
			_show_live(state)
		Phase.LANDED, Phase.LOST:
			_show_report(state)
	if was != _phase:
		changed.emit()


## Dismisses a landed or lost flight.
func close() -> void:
	if _phase != Phase.LANDED and _phase != Phase.LOST:
		return
	_phase = Phase.HIDDEN
	visible = false
	changed.emit()


## Shows the photo's [param view] (of [param target_id] for a close look).
func show_view(view: MothFrameRules.View, target_id: StringName = &"") -> void:
	_view = view
	_view_target = target_id
	refresh()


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


## Returns the Close button.
func get_close_button() -> Button:
	return _close_button


## Returns the minutes-to-landing line.
func get_landing_text() -> String:
	return _landing.text


## Returns the outcome said plainly; "" while the Drone is out.
func get_headline() -> String:
	return _headline.text


## Returns the readings as shown: each group's title, then each of its lines.
func get_readings_text() -> PackedStringArray:
	var texts: PackedStringArray = []
	for child: Node in _readings.get_children():
		if child is Label:
			texts.append((child as Label).text)
	return texts


## Returns the view keys under the photo, in order.
func get_view_keys() -> Array[Button]:
	var keys: Array[Button] = []
	for child: Node in _views.get_children():
		if child is Button and not child.is_queued_for_deletion():
			keys.append(child as Button)
	return keys


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	close()


func _build_column() -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(COLUMN_WIDTH, 0.0)
	column.add_theme_constant_override(&"separation", 8)
	var heading := HBoxContainer.new()
	var title := Label.new()
	title.text = &"DRONE_READINGS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	_close_button.text = &"MOTH_CLOSE"
	heading.add_child(_close_button)
	column.add_child(heading)
	_landing.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_landing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_landing)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_readings.add_theme_constant_override(&"separation", 2)
	_readings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_readings)
	return column


func _show_live(state: GameState) -> void:
	var flight: DroneFlight = state.probes.flight
	_world = flight.world_id
	var total: int = DroneRules.flight_ticks(DroneRules.fitted(state))
	_flown = maxi(0, total - flight.ticks_left)
	_landing.text = MothText.landing_in(flight.ticks_left)
	_headline.text = ""
	_close_button.visible = false
	_set_readings([])
	_set_view_keys(state, false)
	var header: String = "%s   %s" % [MothText.rec(_flown), MothText.world_name(state, _world)]
	var scene: WorldScene = SceneNow.of(state, _world)
	if scene == null:
		_frame.show_lost(header, "", "")
		return
	var caption: String = GateRoomFormat.translate(&"DRONE_IN_FLIGHT")
	_frame.show_frame(MothFrameRules.params_for(scene), header, caption)


func _show_report(state: GameState) -> void:
	_landing.text = ""
	_close_button.visible = true
	var header: String = "%s   %s" % [MothText.rec(_flown), MothText.world_name(state, _world)]
	var has_photo: bool = _phase == Phase.LANDED or _reason == &"hazard"
	_set_view_keys(state, has_photo)
	if not has_photo:
		_headline.text = MothText.loss_reason(_reason)
		_set_readings([])
		var title: String = GateRoomFormat.translate(&"MOTH_SIGNAL_LOST")
		_frame.show_lost(header, title, _headline.text)
		return
	var outcome: int = DroneRules.Outcome.LOST if _phase == Phase.LOST else _outcome
	_headline.text = DroneReadings.headline(outcome)
	_set_readings(DroneReadings.groups(state, _world, outcome, _read, _fitted))
	var scene: WorldScene = SceneNow.of(state, _world)
	if scene == null:
		_frame.show_lost(header, "", "")
		return
	var caption: String = ""
	if _phase == Phase.LOST:
		caption = GateRoomFormat.translate(&"MOTH_SIGNAL_LOST")
	_frame.show_frame(MothFrameRules.params_for(scene, _view, _view_target), header, caption)


func _set_readings(groups: Array[DroneReadings.Group]) -> void:
	for child: Node in _readings.get_children():
		_readings.remove_child(child)
		child.queue_free()
	for group: DroneReadings.Group in groups:
		var title := _label(group.title)
		title.add_theme_font_size_override(&"font_size", GROUP_TITLE_SIZE)
		_readings.add_child(title)
		for line: String in group.lines:
			var label := _label(line)
			label.add_theme_font_size_override(&"font_size", LINE_SIZE)
			_readings.add_child(label)


## Rebuilds the view keys: Wide, Sky and each close look of the world, when [param has_photo].
func _set_view_keys(state: GameState, has_photo: bool) -> void:
	for child: Node in _views.get_children():
		_views.remove_child(child)
		child.queue_free()
	_views.visible = has_photo
	if not has_photo:
		return
	_add_view_key(GateRoomFormat.translate(&"DRONE_VIEW_WIDE"), MothFrameRules.View.WIDE, &"")
	_add_view_key(GateRoomFormat.translate(&"DRONE_VIEW_SKY"), MothFrameRules.View.SKY, &"")
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, _world)
	for photo: Dictionary in state.probes.photos:
		if photo["world_id"] != String(_world) or photo["kind"] != "close_look":
			continue
		var target_id := StringName(str(photo["target_id"]))
		var target: WorldTarget = facts.find_target(target_id) if facts != null else null
		if target == null:
			continue
		var name: String = GateRoomFormat.translate(target.name_key)
		var text: String = GateRoomFormat.translate(&"DRONE_VIEW_CLOSE").format({"target": name})
		_add_view_key(text, MothFrameRules.View.CLOSE_LOOK, target_id)


func _add_view_key(text: String, view: MothFrameRules.View, target_id: StringName) -> void:
	var key := Button.new()
	key.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	key.text = text
	key.toggle_mode = true
	key.button_pressed = view == _view and target_id == _view_target
	key.pressed.connect(show_view.bind(view, target_id))
	_views.add_child(key)


func _label(text: String) -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(COLUMN_WIDTH - 16.0, 0.0)
	label.text = text
	return label


func _on_event(..._args: Array) -> void:
	refresh()


func _on_drone_landed(world_id: StringName, outcome: int, modules: Array) -> void:
	_start_report(world_id)
	_outcome = outcome
	_read.assign(modules)
	_phase = Phase.LANDED
	refresh()
	changed.emit()


func _on_drone_lost(world_id: StringName, reason: StringName) -> void:
	_start_report(world_id)
	_reason = reason
	_phase = Phase.LOST
	refresh()
	changed.emit()


func _start_report(world_id: StringName) -> void:
	_world = world_id
	_reason = &""
	_read.clear()
	_fitted.clear()
	if _simulation != null:
		for module: DroneRules.Module in DroneRules.fitted(_simulation.state):
			_fitted.append(module as int)
	_view = MothFrameRules.View.WIDE
	_view_target = &""
