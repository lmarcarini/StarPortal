class_name ArtefactScreen
extends Control
## The artefacts screen, full screen over the Gate station or the Office desk: on the left our
## Ring ([FixedArtefacts]), then every artefact and specimen held, in the middle the chosen
## artefact in 3D, on the right the ArtefactInfo with EXAMINE, STUDY and the places it can be
## moved to. EXAMINE clears the sides for a close look
## at the object, with what a close look shows written under it; CLOSE, Esc or (B) steps back
## out of the close look first, then closes the screen. The clock is not held.
## Bible: docs/content/m4-core-systems.md section 5 (The artefacts screen)

## The screen closed.
signal closed

const _SIDE_LIST: float = 340.0
const _SIDE_INFO: float = 560.0

var _simulation: Simulation = null
var _uid: int = -1
var _shown_uid: int = -1
var _shown: int = 0
var _examining: bool = false
var _body: HBoxContainer = HBoxContainer.new()
var _list_scroll: ScrollContainer = ScrollContainer.new()
var _list: VBoxContainer = VBoxContainer.new()
var _stage: ArtefactStage = ArtefactStage.new()
var _notes: Label = Label.new()
var _hint: Label = Label.new()
var _info_scroll: ScrollContainer = ScrollContainer.new()
var _info: ArtefactInfo = ArtefactInfo.new()
var _message: Label = Label.new()
var _close: BigKey = BigKey.new()


func _init() -> void:
	name = &"ArtefactScreen"
	add_to_group(HallArtefacts.COVER_GROUP)
	visible = false
	z_index = 20
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	add_to_group(Wire.COVER_GROUP)
	visibility_changed.connect(_refresh_music)
	var ground := ColorRect.new()
	ground.color = DialogueScreen.GROUND
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ground)
	_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	_body.add_theme_constant_override(&"separation", 28)
	add_child(_body)
	_side(_list_scroll, _list, _SIDE_LIST)
	_list.add_theme_constant_override(&"separation", 10)
	_body.add_child(_list_scroll)
	_body.add_child(_build_middle())
	_body.add_child(_build_right())
	_info.examine_requested.connect(set_examining.bind(true))
	_info.study_requested.connect(_on_study)
	_info.move_requested.connect(_on_move)


func _enter_tree() -> void:
	EventBus.artefact_arrived.connect(_on_arrived)
	for bus_signal: Signal in _signals():
		bus_signal.connect(_on_changed)


func _exit_tree() -> void:
	Audio.set_music_cover(self, &"")
	EventBus.artefact_arrived.disconnect(_on_arrived)
	for bus_signal: Signal in _signals():
		bus_signal.disconnect(_on_changed)


# The screen has music of its own while it is seen.
func _refresh_music() -> void:
	Audio.set_music_cover(self, &"music_artefact" if is_visible_in_tree() else &"")


## Reads [param simulation].
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	_uid = -1
	_shown_uid = -1
	hide()


## Shows the screen on the artefact that came last or was chosen since, or on the first.
func open() -> void:
	if _simulation == null or _listed(_simulation.state).is_empty():
		return
	_message.text = ""
	set_examining(false)
	show()
	refresh(true)
	_close.grab_focus.call_deferred()


## Closes the screen.
func close() -> void:
	set_examining(false)
	if visible:
		hide()
		closed.emit()


## Chooses the artefact [param uid].
func choose(uid: int) -> void:
	_uid = uid
	_message.text = ""
	refresh(true)


## Goes into the close look or back out of it.
func set_examining(on: bool) -> void:
	_examining = on
	_list_scroll.visible = not on
	_info_scroll.visible = not on
	_notes.visible = on and not _notes.text.is_empty()
	_hint.visible = on
	_close.text = "ARTEFACT_KEY_BACK" if on else "HW_KEY_CLOSE"
	if on:
		_stage.grab_focus()


## True during the close look.
func is_examining() -> bool:
	return _examining


## Rebuilds the list and the info when what they show changed, or when [param force].
func refresh(force: bool = false) -> void:
	if _simulation == null:
		return
	var state: GameState = _simulation.state
	var records: Array[ArtefactRecord] = _listed(state)
	if records.is_empty():
		close()
		return
	var record: ArtefactRecord = records[0]
	for other: ArtefactRecord in records:
		record = other if other.uid == _uid else record
	_uid = record.uid
	var now: int = ArtefactText.fingerprint(state, record)
	if now == _shown and not force:
		return
	_shown = now
	_fill_list(state)
	_info.show_record(state, record)
	if _shown_uid != _uid:
		_shown_uid = _uid
		var def: ArtefactDef = state.artefact_defs.get(record.artefact)
		_stage.show_artefact(def)
		_notes.text = "" if def == null or def.examine_key.is_empty() else tr(def.examine_key)


## The artefact shown, or −1.
func get_uid() -> int:
	return _uid


## The info column.
func get_info() -> ArtefactInfo:
	return _info


## The 3D view.
func get_stage() -> ArtefactStage:
	return _stage


## The CLOSE key (BACK during the close look).
func get_close_key() -> BigKey:
	return _close


## The list's artefact buttons: our Ring, then the others in arrival order.
func get_rows() -> Array[Button]:
	var found: Array[Button] = []
	found.assign(_list.find_children("*", "Button", false, false))
	return found


## The last refusal ("" when none).
func get_message() -> String:
	return _message.text


## What the close look says ("" when the artefact has no such text).
func get_notes() -> String:
	return _notes.text


func _build_middle() -> VBoxContainer:
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override(&"separation", 14)
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_child(_stage)
	for label: Label in [_notes, _hint]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.visible = false
		middle.add_child(label)
	_notes.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_notes.add_theme_font_size_override(&"font_size", 26)
	_hint.text = "ARTEFACT_EXAMINE_HINT"
	_hint.add_theme_font_size_override(&"font_size", 20)
	_hint.add_theme_color_override(&"font_color", UiPalette.TEXT_DIM)
	_close.name = "CloseKey"
	_close.text = "HW_KEY_CLOSE"
	_close.label_size = 26
	_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_close.set_meta(&"ui_sound", &"back")
	_close.activated.connect(_step_back)
	middle.add_child(_close)
	return middle


func _build_right() -> ScrollContainer:
	_side(_info_scroll, null, _SIDE_INFO)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 12)
	_info_scroll.add_child(column)
	column.add_child(_info)
	_message.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.add_theme_color_override(&"font_color", UiPalette.WARN)
	column.add_child(_message)
	return _info_scroll


func _side(scroll: ScrollContainer, content: Control, width: float) -> void:
	scroll.custom_minimum_size = Vector2(width, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if content != null:
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(content)


func _fill_list(state: GameState) -> void:
	var had_focus: int = -1
	for child: Node in _list.get_children():
		if child is Button and (child as Button).has_focus():
			had_focus = child.get_index()
		_list.remove_child(child)
		child.queue_free()
	for record: ArtefactRecord in _listed(state):
		var row := Button.new()
		row.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		row.toggle_mode = true
		row.button_pressed = record.uid == _uid
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.custom_minimum_size = Vector2(0, 76)
		row.text = ArtefactText.list_line(state, record)
		row.pressed.connect(choose.bind(record.uid))
		_list.add_child(row)
		ArtefactInfo.pad(row)
	for specimen: SpecimenRecord in state.artefacts.specimens:
		var line := Label.new()
		line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.text = SpecimenText.line(state, specimen)
		_list.add_child(line)
	if had_focus >= 0 and had_focus < _list.get_child_count():
		(_list.get_child(had_focus) as Control).grab_focus()


func _on_study(project: StringName) -> void:
	var result: CommandResult = _simulation.submit(StartResearchCommand.create(project))
	_message.text = "" if result.is_ok else LabText.refusal(result, _simulation.state)
	refresh(true)


func _on_move(place: int) -> void:
	var record: ArtefactRecord = ArtefactRules.find(_simulation.state, _uid)
	if record == null:
		return
	var result: CommandResult = _simulation.submit(ArtefactMoves.command(record, place))
	_message.text = "" if result.is_ok else ArtefactText.refusal(result.error_code)
	refresh(true)


func _step_back() -> void:
	if _examining:
		set_examining(false)
		_close.grab_focus()
	else:
		close()


# The next look is at what just came home.
func _on_arrived(uid: int) -> void:
	if not visible:
		_uid = uid


func _on_changed(_a: Variant = null, _b: Variant = null) -> void:
	if visible:
		refresh()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		_step_back()
		get_viewport().set_input_as_handled()


static func _listed(state: GameState) -> Array[ArtefactRecord]:
	return FixedArtefacts.records(state) + state.artefacts.items


static func _signals() -> Array[Signal]:
	return [
		EventBus.artefact_arrived,
		EventBus.artefact_moved,
		EventBus.artefact_taken,
		EventBus.artefact_studied,
		EventBus.research_started,
		EventBus.tick_advanced,
	]
