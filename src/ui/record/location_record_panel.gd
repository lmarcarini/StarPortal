class_name LocationRecordPanel
extends PanelContainer
## One world's location record, read as an intelligence dossier: the record's name (the player's,
## else "Unnamed location") with the world's designation and record status, a Name field to rename
## it (RenameWorldCommand), **Dial** (enabled while the Address Book holds the address; emits
## [signal dial_requested]), **REPORT** with what a report would pay now (ReportWorldCommand,
## M11-07; greyed with nothing new) and **Plan expedition** (enabled once Expeditions unlock on a
## world Probed or beyond; emits [signal plan_requested]). Below, scrolling: the large visual (the
## Drone's latest photo, or a note that none was taken), then each section of RecordText with its
## rows (field, value as known, knowledge and source; a Confirmed threat's reasons under it). Reads
## state only; it submits the rename and the report.
## Bible: docs/content/location-record.md section 5 (the record), section 1 (first dial: the
## player names it)

## Emitted when **Plan expedition** is pressed, with the world shown.
signal plan_requested(world_id: StringName)
## Emitted when **Dial** is pressed, with the world shown.
signal dial_requested(world_id: StringName)

## Size of the large visual.
const VISUAL_SIZE: Vector2 = Vector2(480, 270)
const _TITLE_SIZE: int = 22
const _SECTION_SIZE: int = 18
const _NOTE_SIZE: int = 13
const _VALUE_WIDTH: float = 220.0
const _LABEL_WIDTH: float = 190.0
const _STRIP_SCENE: PackedScene = preload("res://src/ui/gate_room/address_strip.tscn")

var _simulation: Simulation = null
var _world_id: StringName = &""
## The world whose name the Name field holds (it is not reloaded while it has focus).
var _name_world: StringName = &""
var _title: Label = Label.new()
var _subtitle: Label = Label.new()
var _empty: Label = Label.new()
var _name_row: HBoxContainer = HBoxContainer.new()
var _name_field: LineEdit = LineEdit.new()
var _dial: Button = Button.new()
var _report: Button = Button.new()
var _plan: Button = Button.new()
var _scroll: ScrollContainer = ScrollContainer.new()
var _frame: MothFrame = MothFrame.new()
var _no_photo: Label = Label.new()
var _drone_photo: DroneRecordPhoto = DroneRecordPhoto.new()
var _body: VBoxContainer = VBoxContainer.new()
var _ground_photos: GroundPhotoStrip = GroundPhotoStrip.new()
var _rows: PackedStringArray = []
var _titles: PackedStringArray = []


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override(&"separation", 8)
	add_child(layout)
	layout.add_child(_build_header())
	layout.add_child(_build_name_row())
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.text = &"RECORD_EMPTY"
	layout.add_child(_empty)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	layout.add_child(_scroll)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override(&"separation", 10)
	_frame.custom_minimum_size = VISUAL_SIZE
	_frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_drone_photo.custom_minimum_size = VISUAL_SIZE
	_drone_photo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	inner.add_child(_drone_photo)
	inner.add_child(_frame)
	_no_photo.text = &"RECORD_NO_PHOTO"
	_no_photo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inner.add_child(_no_photo)
	_body.add_theme_constant_override(&"separation", 6)
	inner.add_child(_body)
	inner.add_child(_ground_photos)
	_scroll.add_child(inner)
	_set_shown(false)


## Connects the panel to [param simulation] (for the rename); no world is shown.
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	clear()


## Shows the record of [param world_id] from [param state].
func show_world(world_id: StringName, state: GameState) -> void:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null:
		clear()
		return
	_world_id = world_id
	_title.text = RecordText.title(state, world_id)
	_subtitle.text = (
		tr(&"RECORD_SUBTITLE")
		. format(
			{
				"name": AddressBookText.name_of_world(world_id, state),
				"status": RecordText.status(state, world_id),
			}
		)
	)
	if not _name_field.has_focus() or _name_world != world_id:
		_name_field.text = state.worlds.name_of(world_id)
		_name_world = world_id
	_show_visual(state, world_id)
	_show_sections(RecordText.sections(state, world_id))
	_ground_photos.show_world(state, world_id)
	_show_dial(world_id, state)
	_show_report(world_id, state)
	_show_plan(world_id, state)
	_set_shown(true)


## Shows no world, only the hint to pick one.
func clear() -> void:
	_world_id = &""
	_title.text = ""
	_subtitle.text = ""
	_name_field.text = ""
	_name_world = &""
	_show_sections([])
	_ground_photos.visible = false
	_set_shown(false)


## Returns the world shown, or &"" when none is.
func get_world_id() -> StringName:
	return _world_id


## Returns the record's title (the player's name or "Unnamed location").
func get_title_text() -> String:
	return _title.text


## Returns the line under the title (designation and record status).
func get_subtitle_text() -> String:
	return _subtitle.text


## Returns the section titles shown, in order.
func get_section_titles() -> PackedStringArray:
	return _titles


## Returns every row shown as "label | value | note", in order (a reasons line as
## "  | reasons |").
func get_rows_text() -> PackedStringArray:
	return _rows


## Returns the value shown in the row labelled [param label] (the first match), or "" with none.
func get_value_of(label: String) -> String:
	for line: String in _rows:
		var parts: PackedStringArray = line.split(" | ")
		if parts.size() >= 2 and parts[0] == label:
			return parts[1]
	return ""


## Returns the Name field.
func get_name_field() -> LineEdit:
	return _name_field


## Returns the large visual.
func get_frame() -> MothFrame:
	return _frame


## Returns the Drone's 3D photo view (hidden unless a photo is showing).
func get_drone_photo() -> DroneRecordPhoto:
	return _drone_photo


## Returns the ground photos of the teams' trips (hidden with none).
func get_ground_photos() -> GroundPhotoStrip:
	return _ground_photos


## Returns the "no photo yet" note.
func get_no_photo_label() -> Label:
	return _no_photo


## Returns the **Dial** button.
func get_dial_button() -> Button:
	return _dial


## Returns the **REPORT** button.
func get_report_button() -> Button:
	return _report


## Returns the **Plan expedition** button.
func get_plan_button() -> Button:
	return _plan


## The control a gamepad reaches first: **Dial**.
func get_first_focus() -> Control:
	return _dial


func _build_header() -> Control:
	var header := HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 8)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override(&"font_size", _TITLE_SIZE)
	for label: Label in [_title, _subtitle]:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		names.add_child(label)
	header.add_child(names)
	_dial.name = "Dial"
	_dial.text = &"RECORD_DIAL"
	_dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dial.pressed.connect(func() -> void: dial_requested.emit(_world_id))
	header.add_child(_dial)
	_report.name = "Report"
	_report.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_report.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_report.pressed.connect(submit_report)
	header.add_child(_report)
	_plan.name = "PlanExpedition"
	_plan.text = &"WORLD_PLAN_EXPEDITION"
	_plan.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_plan.pressed.connect(func() -> void: plan_requested.emit(_world_id))
	header.add_child(_plan)
	return header


func _build_name_row() -> Control:
	var label := Label.new()
	label.text = &"RECORD_NAME"
	_name_row.add_child(label)
	_name_field.name = "NameField"
	_name_field.max_length = WorldNames.MAX_LENGTH
	_name_field.placeholder_text = WorldNames.DEFAULT_KEY
	_name_field.custom_minimum_size.x = 260.0
	_name_field.text_submitted.connect(func(_t: String) -> void: submit_name())
	_name_field.focus_exited.connect(submit_name)
	_name_row.add_child(_name_field)
	return _name_row


## Renames the world the Name field belongs to, to its text, when it differs from the saved
## name.
func submit_name() -> void:
	if _simulation == null or _name_world.is_empty():
		return
	var text: String = WorldNames.normalised(_name_field.text)
	if text == _simulation.state.worlds.name_of(_name_world):
		return
	_simulation.submit(RenameWorldCommand.create(_name_world, text))


## Sends the report on the world shown (what REPORT shows is paid at once).
func submit_report() -> void:
	if _simulation == null or _world_id.is_empty():
		return
	_simulation.submit(ReportWorldCommand.create(_world_id))


func _show_visual(state: GameState, world_id: StringName) -> void:
	var has_photo: bool = state.probes.has_photo(world_id, "wide")
	var scene: WorldScene = SceneNow.of(state, world_id) if has_photo else null
	_drone_photo.visible = false
	_frame.visible = scene != null
	_no_photo.visible = scene == null
	if scene == null:
		return
	var stamp: String = DronePhotoRules.stamp(
		AddressBookText.name_of_world(world_id, state),
		ClockPlate.time_text(_wide_photo_tick(state, world_id))
	)
	if _drone_photo.show_photo(scene, stamp):
		_frame.visible = false
		return
	var header: String = AddressBookText.name_of_world(world_id, state)
	_frame.show_frame(MothFrameRules.params_for(scene), header, "")


## The tick the Drone's wide photo of [param world_id] was taken.
func _wide_photo_tick(state: GameState, world_id: StringName) -> int:
	for photo: Dictionary in state.probes.photos:
		if photo["world_id"] == String(world_id) and photo["kind"] == "wide":
			return type_convert(photo["tick"], TYPE_INT)
	return state.clock.tick


func _show_sections(sections: Array[RecordText.Section]) -> void:
	for child: Node in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_rows = []
	_titles = []
	for section: RecordText.Section in sections:
		var title := _label(section.title)
		title.add_theme_font_size_override(&"font_size", _SECTION_SIZE)
		title.add_theme_color_override(&"font_color", RefPaint.AMBER)
		_body.add_child(title)
		_titles.append(section.title)
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override(&"h_separation", 12)
		for row: RecordText.Row in section.rows:
			_add_row(grid, row)
		_body.add_child(grid)


func _add_row(grid: GridContainer, row: RecordText.Row) -> void:
	var label := _label(row.label)
	label.custom_minimum_size.x = _LABEL_WIDTH
	grid.add_child(label)
	grid.add_child(_value_of(row))
	var note := _label(row.note)
	note.add_theme_font_size_override(&"font_size", _NOTE_SIZE)
	grid.add_child(note)
	_rows.append("%s | %s | %s" % [row.label, row.value, row.note])
	if row.reasons.is_empty():
		return
	grid.add_child(_label(""))
	var reasons := _label(row.reasons)
	reasons.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reasons.custom_minimum_size.x = _VALUE_WIDTH
	reasons.add_theme_font_size_override(&"font_size", _NOTE_SIZE)
	grid.add_child(reasons)
	grid.add_child(_label(""))
	_rows.append("  | %s | " % row.reasons)


## The value cell of [param row]: its address as drawn glyphs, or its text.
func _value_of(row: RecordText.Row) -> Control:
	if row.address != null:
		var strip: AddressStrip = _STRIP_SCENE.instantiate() as AddressStrip
		strip.icon_size = 24
		strip.setup(row.address)
		return strip
	var value := _label(row.value)
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value.custom_minimum_size.x = _VALUE_WIDTH
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return value


func _label(text: String) -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	return label


func _set_shown(is_shown: bool) -> void:
	_empty.visible = not is_shown
	_scroll.visible = is_shown
	_name_row.visible = is_shown
	_dial.visible = is_shown
	_report.visible = is_shown
	_plan.visible = is_shown


## Enables **Dial** while the Address Book holds the world's address; else greys it.
func _show_dial(world_id: StringName, state: GameState) -> void:
	var known: bool = WorldReportText.address_of(world_id, state) != null
	_dial.disabled = not known
	_dial.tooltip_text = &"" if known else &"RECORD_DIAL_NO_ADDRESS"


## Shows what a report on the world would pay now; greyed with nothing new.
func _show_report(world_id: StringName, state: GameState) -> void:
	var lines: Array[ReportRules.Line] = ReportRules.due(state, world_id)
	_report.text = RecordReportText.key_text(lines)
	_report.tooltip_text = RecordReportText.hover(lines)
	_report.disabled = ReportRules.total_k(lines) <= 0


## Enables Plan expedition once Expeditions unlock on a world Probed or beyond; else greys it
## with the reason.
func _show_plan(world_id: StringName, state: GameState) -> void:
	var tooltip: StringName = &""
	if not ExpeditionUnlock.is_unlocked(state):
		tooltip = &"WORLD_PLAN_EXPEDITION_LATER"
	elif not state.worlds.has_reached(world_id, WorldsState.WorldStatus.PROBED):
		tooltip = &"WORLD_PLAN_EXPEDITION_NOT_PROBED"
	_plan.disabled = not tooltip.is_empty()
	_plan.tooltip_text = tooltip
