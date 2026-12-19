class_name LocationRecordPanel
extends PanelContainer
## One location's folder (M18-05): a manila folder open on two pages. The left page is the
## objective block: the Drone's photo, the record's name (the player's, else "Unnamed location")
## with a Name field to rename it (RenameWorldCommand), the address code and status line
## ("K 4·7 R  ·  SURVEYED · 2 TRIPS"), Biome, Temperature and Atmosphere, the threat stamp and the
## six study subjects on file (RecordFolderFacts), and three keys: **DIAL** (enabled while the
## Address Book holds the address; emits [signal dial_requested]), **REPORT** with what a report
## pays now (ReportWorldCommand; off with nothing new) and **PLAN TRIP** (enabled once Expeditions
## unlock on a world Probed or beyond; emits [signal plan_requested]). The right page scrolls: the
## points of interest, then the field notes (RecordFolderText.notes) and the teams' ground photos.
## Never the world's authored name. Reads state only; it submits the rename and the report.
## Bible: docs/content/m18-simple-record.md section 3, docs/content/location-record.md section 1
## (first dial: the player names it)

## Emitted when **PLAN TRIP** is pressed, with the world shown.
signal plan_requested(world_id: StringName)
## Emitted when **DIAL** is pressed, with the world shown.
signal dial_requested(world_id: StringName)

## Size of the photo on the left page.
const VISUAL_SIZE: Vector2 = Vector2(400, 225)
const _TITLE_SIZE: int = 26
const _LEFT_WIDTH: float = 430.0
const _KEY_SIZE: Vector2 = Vector2(110, 72)

var _simulation: Simulation = null
var _world_id: StringName = &""
## The world whose name the Name field holds (it is not reloaded while it has focus).
var _name_world: StringName = &""
var _title: Label = Label.new()
var _subtitle: Label = Label.new()
var _empty: Label = Label.new()
var _pages: HBoxContainer = HBoxContainer.new()
var _name_field: LineEdit = LineEdit.new()
var _dial: RefKey = RefKey.new()
var _report: RefKey = RefKey.new()
var _plan: RefKey = RefKey.new()
var _frame: MothFrame = MothFrame.new()
var _no_photo: Label = Label.new()
var _drone_photo: DroneRecordPhoto = DroneRecordPhoto.new()
var _facts: RecordFolderFacts = RecordFolderFacts.new()
var _points: Label = Label.new()
var _body: RecordSectionsView = RecordSectionsView.new()
var _ground_photos: GroundPhotoStrip = GroundPhotoStrip.new()


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override(&"panel", RecordFolderLook.paper(DeskPaint.MANILA, 10))
	theme = RecordFolderLook.ink_theme()
	var layout := VBoxContainer.new()
	add_child(layout)
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.text = &"RECORD_EMPTY"
	layout.add_child(_empty)
	_pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pages.add_theme_constant_override(&"separation", 8)
	_pages.add_child(_page(_build_left(), _LEFT_WIDTH, _build_keys()))
	_pages.add_child(_page(_build_right(), 0.0, null))
	layout.add_child(_pages)
	_set_shown(false)


## Connects the panel to [param simulation] (for the rename); no world is shown.
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	clear()


## Shows the folder of [param world_id] from [param state].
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
				"name": AddressCode.of_world(world_id, state),
				"status": RecordFolderText.status_line(state, world_id),
			}
		)
	)
	if not _name_field.has_focus() or _name_world != world_id:
		_name_field.text = state.worlds.name_of(world_id)
		_name_world = world_id
	_show_visual(state, world_id)
	_facts.show_world(state, world_id)
	_show_points(state, world_id)
	_body.show_sections(RecordFolderText.notes(state, world_id))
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
	_body.show_sections([])
	_ground_photos.visible = false
	_set_shown(false)


## Returns the world shown, or &"" when none is.
func get_world_id() -> StringName:
	return _world_id


## Returns the record's title (the player's name or "Unnamed location").
func get_title_text() -> String:
	return _title.text


## Returns the line under the title (address code and status line).
func get_subtitle_text() -> String:
	return _subtitle.text


## Returns the field notes' group titles, in order.
func get_section_titles() -> PackedStringArray:
	return _body.get_section_titles()


## Returns every field-notes row as "label | value | note", in order.
func get_rows_text() -> PackedStringArray:
	return _body.get_rows_text()


## Returns the value shown beside [param label]: the objective block first, then the field
## notes; "" with none.
func get_value_of(label: String) -> String:
	var objective: String = _facts.get_value_of(label)
	if not objective.is_empty():
		return objective
	for line: String in _body.get_rows_text():
		var parts: PackedStringArray = line.split(" | ")
		if parts.size() >= 2 and parts[0] == label:
			return parts[1]
	return ""


## Returns the objective block (threat stamp, study icons).
func get_facts() -> RecordFolderFacts:
	return _facts


## Returns the Name field.
func get_name_field() -> LineEdit:
	return _name_field


## Returns the photo's moth frame (the fallback when the 3D photo cannot show).
func get_frame() -> MothFrame:
	return _frame


## Returns the "no photo yet" note.
func get_no_photo_label() -> Label:
	return _no_photo


## Returns the **DIAL** key.
func get_dial_button() -> RefKey:
	return _dial


## Returns the **REPORT** key.
func get_report_button() -> RefKey:
	return _report


## Returns the **PLAN TRIP** key.
func get_plan_button() -> RefKey:
	return _plan


## The control a gamepad reaches first: **DIAL**.
func get_first_focus() -> Control:
	return _dial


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


func _build_left() -> Control:
	var left := VBoxContainer.new()
	left.add_theme_constant_override(&"separation", 8)
	for photo: Control in [_drone_photo, _frame]:
		photo.custom_minimum_size = VISUAL_SIZE
		photo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		left.add_child(photo)
	_drone_photo.visibility_changed.connect(_on_drone_photo_shown)
	_no_photo.text = &"RECORD_NO_PHOTO"
	_no_photo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_no_photo)
	_title.add_theme_font_size_override(&"font_size", _TITLE_SIZE)
	for label: Label in [_title, _subtitle]:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		left.add_child(label)
	_name_field.name = "NameField"
	_name_field.max_length = WorldNames.MAX_LENGTH
	_name_field.placeholder_text = &"RECORD_NAME_PLACEHOLDER"
	_name_field.text_submitted.connect(func(_t: String) -> void: submit_name())
	_name_field.focus_exited.connect(submit_name)
	left.add_child(_name_field)
	left.add_child(_facts)
	return left


func _build_keys() -> Control:
	var keys := HBoxContainer.new()
	keys.add_theme_constant_override(&"separation", 8)
	var entries: Array = [
		[_dial, "Dial", &"gate", &"RECORD_KEY_DIAL"],
		[_report, "Report", &"funds", &"RECORD_REPORT"],
		[_plan, "PlanExpedition", &"team", &"RECORD_KEY_PLAN_TRIP"],
	]
	for entry: Array in entries:
		var key: RefKey = entry[0]
		key.name = entry[1]
		key.icon_id = entry[2]
		key.label = entry[3]
		key.label_size = 16
		key.custom_minimum_size = _KEY_SIZE
		keys.add_child(key)
	_report.custom_minimum_size.x = _KEY_SIZE.x * 1.5
	_dial.pressed.connect(func() -> void: dial_requested.emit(_world_id))
	_report.pressed.connect(submit_report)
	_plan.pressed.connect(func() -> void: plan_requested.emit(_world_id))
	return keys


func _build_right() -> Control:
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override(&"separation", 10)
	right.add_child(_heading(&"RECORD_POINTS_OF_INTEREST"))
	_points.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_points.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_points)
	right.add_child(_heading(&"RECORD_FIELD_NOTES"))
	right.add_child(_body)
	right.add_child(_ground_photos)
	return right


## A sheet of paper holding [param content] in a scroll, [param width] wide (0: fills), with
## [param footer] under the scroll when given.
func _page(content: Control, width: float, footer: Control) -> Control:
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override(&"panel", RecordFolderLook.paper(DeskPaint.SHEET, 14))
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if width > 0.0:
		sheet.custom_minimum_size.x = width
	else:
		sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	column.add_child(scroll)
	if footer != null:
		column.add_child(footer)
	sheet.add_child(column)
	return sheet


func _heading(key: StringName) -> Label:
	var heading := Label.new()
	heading.text = key
	heading.add_theme_font_override(&"font", RefText.LABEL)
	heading.add_theme_font_size_override(&"font_size", 18)
	heading.modulate = Color(1, 1, 1, 0.75)
	return heading


func _show_visual(state: GameState, world_id: StringName) -> void:
	var has_photo: bool = state.probes.has_photo(world_id, "wide")
	var scene: WorldScene = SceneNow.of(state, world_id) if has_photo else null
	_drone_photo.visible = false
	_frame.visible = scene != null
	_no_photo.visible = scene == null
	if scene == null:
		return
	var code: String = AddressCode.of_world(world_id, state)
	var stamp: String = DronePhotoRules.stamp(
		code, ClockPlate.time_text(_wide_photo_tick(state, world_id))
	)
	if _drone_photo.show_photo(scene, stamp):
		_frame.visible = false
		return
	_frame.show_frame(MothFrameRules.params_for(scene), code, "")


## The 3D photo replaces the moth frame once its capture lands.
func _on_drone_photo_shown() -> void:
	if _drone_photo.visible:
		_frame.visible = false


## The tick the Drone's wide photo of [param world_id] was taken.
func _wide_photo_tick(state: GameState, world_id: StringName) -> int:
	for photo: Dictionary in state.probes.photos:
		if photo["world_id"] == String(world_id) and photo["kind"] == "wide":
			return type_convert(photo["tick"], TYPE_INT)
	return state.clock.tick


func _show_points(state: GameState, world_id: StringName) -> void:
	var points: PackedStringArray = RecordFolderText.points_of_interest(state, world_id)
	_points.text = ("\n".join(points) if not points.is_empty() else tr(&"RECORD_POINTS_NONE"))


func _set_shown(is_shown: bool) -> void:
	_empty.visible = not is_shown
	_pages.visible = is_shown
	for key: RefKey in [_dial, _report, _plan]:
		key.visible = is_shown


## Enables **DIAL** while the Address Book holds the world's address; else greys it.
func _show_dial(world_id: StringName, state: GameState) -> void:
	var known: bool = WorldReportText.address_of(world_id, state) != null
	_dial.disabled = not known
	_dial.tooltip_text = &"" if known else &"RECORD_DIAL_NO_ADDRESS"


## Shows what a report on the world would pay now, lit amber; off with nothing new.
func _show_report(world_id: StringName, state: GameState) -> void:
	var lines: Array[ReportRules.Line] = ReportRules.due(state, world_id)
	_report.label = RecordReportText.key_text(lines)
	_report.tooltip_text = RecordReportText.hover(lines)
	_report.disabled = ReportRules.total_k(lines) <= 0
	_report.style = RefPaint.KeyStyle.AMBER


## Enables PLAN TRIP once Expeditions unlock on a world Probed or beyond; else greys it with the
## reason.
func _show_plan(world_id: StringName, state: GameState) -> void:
	var tooltip: StringName = &""
	if not ExpeditionUnlock.is_unlocked(state):
		tooltip = &"WORLD_PLAN_EXPEDITION_LATER"
	elif not state.worlds.has_reached(world_id, WorldsState.WorldStatus.PROBED):
		tooltip = &"WORLD_PLAN_EXPEDITION_NOT_PROBED"
	_plan.disabled = not tooltip.is_empty()
	_plan.tooltip_text = tooltip
