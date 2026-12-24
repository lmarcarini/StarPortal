class_name DroneScreen
extends CanvasLayer
## The Drone's flight screen (docs/content/location-record.md section 4, Step 3): full screen,
## over the frame and its top bar. A flight takes no game time, so the simulation has already
## landed or lost the Drone when this opens; the screen plays it out. LAUNCH (when
## [member launch_source] gives a path): the Drone is seen leaving its station and splashing into
## the Ring (DroneLaunch), over the hall; then a white flash opens on the feed. FEED: the live feed
## (DroneFeed) flies the sweep, with one key, RETURN (or Esc / B), that cuts it short. SUMMARY:
## the photo that went into the record, under a card with the outcome and the photo's estimates
## (DroneReadings), a key to the manual (DroneManualSheet), and BACK (or Esc / B) to the portal.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)

## The screen opened or closed.
signal changed

## Phases: HIDDEN, LAUNCH (seen flying into the Ring), FEED (the sweep plays), SUMMARY (the card
## waits for Back).
enum Phase { HIDDEN, LAUNCH, FEED, SUMMARY }

## Canvas layer: over the frame, under the screen grain.
const LAYER: int = 40
## The summary card's width, and its gap from the bottom.
const CARD_WIDTH: float = 560.0
const CARD_MARGIN: float = 64.0
const HEADLINE_SIZE: int = 22
const LINE_SIZE: int = 18
const BUTTON_FONT: int = 22
## The buttons' least size.
const BUTTON_MIN: Vector2 = Vector2(200, 56)
## Seconds the white flash takes to clear off the feed.
const FLASH_SECONDS: float = 0.6

## Where the launch flies: returns [the Drone's or key's screen Rect2, the Ring's screen centre
## Vector2, its screen radius float, and in the 3D hall the camera's pitch over the Drone],
## or [] to skip the launch and open on the feed.
var launch_source: Callable = Callable()

var _simulation: Simulation = null
var _phase: Phase = Phase.HIDDEN
var _world: StringName = &""
var _outcome: int = DroneRules.Outcome.OK

var _root := Control.new()
var _black := ColorRect.new()
var _launch := DroneLaunch.new()
var _flash := ColorRect.new()
var _flash_tween: Tween = null
var _spec: DroneSetSpec = null
var _lost: bool = false
var _photo := DroneRecordPhoto.new()
var _feed := DroneFeed.new()
var _return_button := Button.new()
var _thermal_button := Button.new()
var _has_thermal: bool = false
var _card := PanelContainer.new()
var _headline := Label.new()
var _lines := VBoxContainer.new()
var _back_button := Button.new()
var _manual := DroneManualSheet.new()


func _init() -> void:
	layer = LAYER
	visible = false
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_to_group(Wire.COVER_GROUP)
	add_child(_root)
	_black.color = Color.BLACK
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_black)
	_photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_photo)
	_root.add_child(_feed)
	_feed.set_cast(_make_team)
	_feed.finished.connect(_on_feed_finished)
	_feed.cut.connect(func() -> void: Audio.cut_drone_flight())
	_return_button.text = &"DRONE_RETURN"
	_style_button(_return_button)
	_return_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_return_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_return_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_return_button.position -= Vector2(CARD_MARGIN, CARD_MARGIN)
	_return_button.pressed.connect(cut_short)
	_root.add_child(_return_button)
	_thermal_button.text = &"DRONE_THERMAL"
	_thermal_button.toggle_mode = true
	_style_button(_thermal_button)
	_thermal_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_thermal_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_thermal_button.position += Vector2(CARD_MARGIN, -CARD_MARGIN)
	_thermal_button.toggled.connect(_on_thermal_toggled)
	_root.add_child(_thermal_button)
	_root.add_child(_build_card())
	_root.add_child(_manual)
	_back_button.pressed.connect(close)
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)
	_root.add_child(_launch)
	_launch.finished.connect(_start_feed.bind(true))


func _enter_tree() -> void:
	EventBus.drone_landed.connect(_on_drone_landed)
	EventBus.drone_lost.connect(_on_drone_lost)
	EventBus.dial_resolved.connect(_on_dial_resolved)
	EventBus.wormhole_closed.connect(_on_wormhole_closed)


func _exit_tree() -> void:
	_refresh_sound(Phase.HIDDEN)
	EventBus.drone_landed.disconnect(_on_drone_landed)
	EventBus.drone_lost.disconnect(_on_drone_lost)
	EventBus.dial_resolved.disconnect(_on_dial_resolved)
	EventBus.wormhole_closed.disconnect(_on_wormhole_closed)


## Connects the screen to [param simulation].
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	_launch.stop()
	_feed.stop()
	_feed.forget_prepared()
	_set_phase(Phase.HIDDEN)


## Plays the flight over [param world_id] that ended with [param outcome] (DroneRules.Outcome).
func play(world_id: StringName, outcome: int) -> void:
	if _simulation == null:
		return
	_world = world_id
	_outcome = outcome
	var state: GameState = _simulation.state
	var scene: WorldScene = SceneNow.of(state, world_id)
	_has_thermal = DroneRules.has_thermal(state)
	_thermal_button.set_pressed_no_signal(false)
	_spec = DroneSetBuilder.for_scene(scene, _has_thermal) if scene != null else null
	_lost = outcome == DroneRules.Outcome.LOST
	_feed.set_static_text(
		GateRoomFormat.translate(&"MOTH_SIGNAL_LOST"), MothText.loss_reason(&"hazard")
	)
	_photo.visible = false
	var path: Array = launch_source.call() if launch_source.is_valid() else []
	if path.size() < 3:
		_start_feed(false)
		return
	var from: Rect2 = path[0]
	var to: Vector2 = path[1]
	var radius: float = path[2]
	_set_phase(Phase.LAUNCH)
	var pitch: float = path[3] if path.size() > 3 else DroneLaunch.PITCH
	_launch.start(from, to, radius, pitch)


## True while the Drone is away: seen leaving, or on the feed.
func is_away() -> bool:
	return _phase == Phase.LAUNCH or _phase == Phase.FEED


## Returns the launch.
func get_launch() -> DroneLaunch:
	return _launch


## Cuts the launch or the feed short: the summary shows at once.
func cut_short() -> void:
	if _phase == Phase.LAUNCH:
		_launch.stop()
		_start_feed(false)
	if _phase == Phase.FEED:
		_feed.stop()


## Dismisses the summary.
func close() -> void:
	if _phase != Phase.SUMMARY:
		return
	_set_phase(Phase.HIDDEN)


## Returns the phase.
func get_phase() -> Phase:
	return _phase


## True while the screen shows.
func is_open() -> bool:
	return _phase != Phase.HIDDEN


## Returns the control that should hold focus: Return during the feed, then Back.
func get_default_focus() -> Control:
	return _back_button if _phase == Phase.SUMMARY else _return_button


## Returns the live feed.
func get_feed() -> DroneFeed:
	return _feed


## Returns the summary's Back button.
func get_back_button() -> Button:
	return _back_button


## Returns the manual beside the summary's photo.
func get_manual() -> DroneManualSheet:
	return _manual


## Returns the feed's Return button.
func get_return_button() -> Button:
	return _return_button


## Returns the thermal camera's toggle (shown in FEED with research E16).
func get_thermal_button() -> Button:
	return _thermal_button


## Returns the summary's headline; "" while the feed plays.
func get_headline() -> String:
	return _headline.text


## Returns the summary's estimate lines, in order.
func get_lines() -> PackedStringArray:
	var texts: PackedStringArray = []
	for child: Node in _lines.get_children():
		if child is Label and not child.is_queued_for_deletion():
			texts.append((child as Label).text)
	return texts


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed(&"ui_cancel"):
		return
	_root.get_viewport().set_input_as_handled()
	if _phase == Phase.LAUNCH or _phase == Phase.FEED:
		cut_short()
	elif not _manual.close():
		close()


func _build_card() -> Control:
	_card.custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.position.y -= CARD_MARGIN
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.05, 0.06, 0.07, 0.85)
	panel.set_corner_radius_all(4)
	panel.set_content_margin_all(24.0)
	_card.add_theme_stylebox_override(&"panel", panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	_card.add_child(column)
	_headline.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_headline.add_theme_font_size_override(&"font_size", HEADLINE_SIZE)
	column.add_child(_headline)
	_lines.add_theme_constant_override(&"separation", 2)
	column.add_child(_lines)
	_back_button.text = &"DRONE_BACK"
	_style_button(_back_button)
	var keys := HBoxContainer.new()
	keys.alignment = BoxContainer.ALIGNMENT_END
	keys.add_theme_constant_override(&"separation", 12)
	_style_button(_manual.get_key())
	keys.add_child(_manual.get_key())
	keys.add_child(_back_button)
	column.add_child(keys)
	return _card


func _style_button(key: Button) -> void:
	key.custom_minimum_size = BUTTON_MIN
	key.add_theme_font_size_override(&"font_size", BUTTON_FONT)


func _set_phase(phase: Phase) -> void:
	var was: Phase = _phase
	_phase = phase
	visible = phase != Phase.HIDDEN
	_black.visible = phase != Phase.LAUNCH
	_return_button.visible = phase == Phase.FEED
	_thermal_button.visible = phase == Phase.FEED and _has_thermal
	_card.visible = phase == Phase.SUMMARY
	_manual.offer(_simulation if phase == Phase.SUMMARY else null)
	if phase == Phase.SUMMARY:
		_fill_summary()
	if was != phase:
		_refresh_sound(phase)
		changed.emit()


# No music from the launch to the card; on the feed, only the Drone is heard.
func _refresh_sound(phase: Phase) -> void:
	Audio.set_music_cover(self, &"" if phase == Phase.HIDDEN else MusicAudioDriver.SILENCE)
	Audio.set_drone_flight(phase == Phase.FEED)


func _fill_summary() -> void:
	_headline.text = DroneReadings.headline(_outcome)
	for child: Node in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
	if _simulation == null:
		return
	var state: GameState = _simulation.state
	var scene: WorldScene = SceneNow.of(state, _world)
	if scene != null:
		_photo.show_photo(scene, _stamp(state, _world), _make_team)
	var lines: PackedStringArray = DroneReadings.lines(state, _world)
	var papers: String = DroneReadings.papers(state, _world)
	if not papers.is_empty():
		lines.append(papers)
	for line: String in lines:
		var label := Label.new()
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override(&"font_size", LINE_SIZE)
		label.text = line
		_lines.add_child(label)


## The team out on the flight's world, for its picture of [param spec]; null with none there.
func _make_team(spec: DroneSetSpec) -> DroneTeam:
	if _simulation == null:
		return null
	var state: GameState = _simulation.state
	return DroneTeam.create(
		spec, DroneTeam.people_at(state, _world), DroneTeam.is_waiting(state, _world)
	)


func _stamp(state: GameState, world_id: StringName) -> String:
	return DronePhotoRules.stamp(
		AddressCode.of_world(world_id, state), ClockPlate.time_text(state.clock.tick)
	)


## Opens the feed, through a white flash when [param flashed] (the Drone just went through).
func _start_feed(flashed: bool) -> void:
	_set_phase(Phase.FEED)
	if _simulation == null:
		return
	_feed.play(_spec, _world, _stamp(_simulation.state, _world), _lost)
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash.color.a = 0.0
	if not flashed or not is_inside_tree():
		return
	_flash.color.a = 1.0
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "color:a", 0.0, FLASH_SECONDS)


func _on_thermal_toggled(on: bool) -> void:
	_feed.set_thermal(on, GateRoomFormat.translate(&"DRONE_THERMAL_TAG"))


func _on_feed_finished() -> void:
	if _phase == Phase.FEED:
		_set_phase(Phase.SUMMARY)


## A wormhole opened: builds the world's set behind the light of the opening Ring, ready for a
## launch (only once there is a Drone to fly).
func _on_dial_resolved(_outcome: int, _key: String) -> void:
	if _simulation == null or not DroneRules.has_bay(_simulation.state):
		return
	var world_id: StringName = _simulation.state.gate.connected_world_id
	if world_id.is_empty():
		return
	var scene: WorldScene = SceneNow.of(_simulation.state, world_id)
	_feed.prepare(DroneSetBuilder.for_scene(scene, DroneRules.has_thermal(_simulation.state)))


func _on_wormhole_closed(_reason: StringName) -> void:
	_feed.forget_prepared()


func _on_drone_landed(world_id: StringName) -> void:
	play(world_id, DroneRules.Outcome.OK)


func _on_drone_lost(world_id: StringName, _reason: StringName) -> void:
	play(world_id, DroneRules.Outcome.LOST)
