class_name LocationRecordPanel
extends PanelContainer
## One location's folder (M18-05; docs/content/m18-simple-record.md section 3): a manila
## folder open on two pages, with three big keys beside it. The left page is the objective block:
## the Drone's photo on a white mat, the record's name (the player's, else "Unnamed location")
## with a pencil that opens the Name field (RenameWorldCommand) and the address code in a box,
## the status line ("SURVEYED · 2 TRIPS"), then RecordFolderFacts (Biome, Temperature,
## Atmosphere, the threat stamp, the study subjects on file). The right page scrolls
## (RecordFolderNotes): points of interest, field notes, ground photos. The keys: **DIAL**
## (enabled while the Address Book holds the address; emits [signal dial_requested]),
## **PLAN TRIP** (once Expeditions unlock on a world Probed or beyond; emits
## [signal plan_requested]) and **REPORT** with what a report pays now (ReportWorldCommand; off
## with nothing new). Never the world's authored name. Reads state only; it submits the rename
## and the report.
## Bible: docs/content/m18-simple-record.md section 3, docs/content/location-record.md section 1
## (first dial: the player names it)

## Emitted when **PLAN TRIP** is pressed, with the world shown.
signal plan_requested(world_id: StringName)
## Emitted when **DIAL** is pressed, with the world shown.
signal dial_requested(world_id: StringName)

## Size of the photo on the left page.
const VISUAL_SIZE: Vector2 = Vector2(380, 200)
const _LEFT_WIDTH: float = 430.0
const _KEY_SIZE: Vector2 = Vector2(128, 128)

var _simulation: Simulation = null
var _world_id: StringName = &""
## The world whose name the Name field holds (it is not reloaded while it has focus).
var _name_world: StringName = &""
var _title: Label = RecordFolderLook.label(RefText.LABEL, 40, DeskPaint.INK, 2)
var _subtitle: Label = RecordFolderLook.caption(&"")
var _code: Label = RecordFolderLook.label(RefText.MONO_BOLD, 18, DeskPaint.INK, 1)
var _pencil: Button = Button.new()
var _empty: Label = Label.new()
var _name_field: LineEdit = LineEdit.new()
var _dial: RefKey = RefKey.new()
var _report: RefKey = RefKey.new()
var _plan: RefKey = RefKey.new()
var _frame: MothFrame = MothFrame.new()
var _no_photo: Label = Label.new()
var _drone_photo: DroneRecordPhoto = DroneRecordPhoto.new()
var _facts: RecordFolderFacts = RecordFolderFacts.new()
var _notes: RecordFolderNotes = RecordFolderNotes.new()
var _folder: PanelContainer = PanelContainer.new()
var _keys: VBoxContainer = VBoxContainer.new()


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	theme = RecordFolderLook.ink_theme()
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override(&"separation", 14)
	add_child(layout)
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.text = &"RECORD_EMPTY"
	_empty.add_theme_color_override(&"font_color", DeskPaint.SHEET)
	_empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(_empty)
	_folder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_folder.add_theme_stylebox_override(&"panel", RecordFolderLook.paper(DeskPaint.MANILA, 10))
	var pages := HBoxContainer.new()
	pages.add_theme_constant_override(&"separation", 6)
	pages.add_child(_page(_build_left(), _LEFT_WIDTH))
	_notes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages.add_child(_page(_notes, 0.0))
	_folder.add_child(pages)
	layout.add_child(_folder)
	layout.add_child(_build_keys())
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
	_title.uppercase = not state.worlds.name_of(world_id).is_empty()
	_subtitle.text = RecordFolderText.status_line(state, world_id)
	if not _name_field.has_focus() or _name_world != world_id:
		_name_field.text = state.worlds.name_of(world_id)
		_name_world = world_id
	_show_visual(state, world_id)
	_facts.show_world(state, world_id)
	_code.text = AddressCode.of_world(world_id, state)
	_notes.show_world(state, world_id)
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
	_code.text = ""
	_notes.clear()
	_set_shown(false)


## Returns the world shown, or &"" when none is.
func get_world_id() -> StringName:
	return _world_id


## Returns the address code in its box.
func get_code_text() -> String:
	return _code.text


## Returns the record's title (the player's name or "Unnamed location").
func get_title_text() -> String:
	return _title.text


## Returns the status line under the name ("SURVEYED · 2 TRIPS").
func get_subtitle_text() -> String:
	return _subtitle.text


## Returns the field notes' group titles, in order.
func get_section_titles() -> PackedStringArray:
	return _notes.get_notes().get_section_titles()


## Returns every field-notes row as "label | value | note", in order.
func get_rows_text() -> PackedStringArray:
	return _notes.get_notes().get_rows_text()


## Returns the value shown beside [param label]: the objective block first, then the field
## notes; "" with none.
func get_value_of(label: String) -> String:
	var objective: String = _facts.get_value_of(label)
	if not objective.is_empty():
		return objective
	for line: String in _notes.get_notes().get_rows_text():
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
	left.add_theme_constant_override(&"separation", 6)
	var mat := PanelContainer.new()
	mat.add_theme_stylebox_override(&"panel", RecordFolderLook.paper(Color8(246, 244, 236), 6))
	mat.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var photos := VBoxContainer.new()
	for photo: Control in [_drone_photo, _frame]:
		photo.custom_minimum_size = VISUAL_SIZE
		photos.add_child(photo)
	_no_photo.custom_minimum_size = VISUAL_SIZE
	_no_photo.text = &"RECORD_NO_PHOTO"
	_no_photo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_no_photo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_no_photo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	photos.add_child(_no_photo)
	mat.add_child(photos)
	left.add_child(mat)
	_drone_photo.visibility_changed.connect(_on_drone_photo_shown)
	left.add_child(_build_name_row())
	_subtitle.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	left.add_child(_subtitle)
	_name_field.name = "NameField"
	_name_field.visible = false
	_name_field.max_length = WorldNames.MAX_LENGTH
	_name_field.placeholder_text = &"RECORD_NAME_PLACEHOLDER"
	_name_field.text_submitted.connect(
		func(_t: String) -> void:
			submit_name()
			_name_field.visible = false
	)
	_name_field.focus_exited.connect(submit_name)
	left.add_child(_name_field)
	left.add_child(_facts)
	return left


## The name, the pencil that opens the Name field, and the address code in its box.
func _build_name_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	row.add_child(_title)
	_pencil.name = "Rename"
	_pencil.flat = true
	_pencil.custom_minimum_size = Vector2(28, 28)
	_pencil.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pencil.tooltip_text = &"RECORD_NAME"
	_pencil.draw.connect(
		func() -> void:
			HardwareIcons.draw(
				_pencil, &"pencil", Rect2(Vector2(4, 4), Vector2(20, 20)), DeskPaint.INK_DIM
			)
	)
	_pencil.pressed.connect(_open_name_field)
	row.add_child(_pencil)
	var box := PanelContainer.new()
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0, 0, 0, 0)
	frame.border_color = DeskPaint.INK
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(3)
	frame.set_content_margin_all(4)
	frame.content_margin_left = 12
	frame.content_margin_right = 12
	box.add_theme_stylebox_override(&"panel", frame)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_code.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(_code)
	row.add_child(box)
	return row


func _open_name_field() -> void:
	_name_field.visible = true
	_name_field.grab_focus()


func _build_keys() -> Control:
	_keys.add_theme_constant_override(&"separation", 14)
	var entries: Array = [
		[_dial, "Dial", &"gate", &"RECORD_KEY_DIAL"],
		[_plan, "PlanExpedition", &"team", &"RECORD_KEY_PLAN_TRIP"],
		[_report, "Report", &"funds", &"RECORD_REPORT"],
	]
	for entry: Array in entries:
		var key: RefKey = entry[0]
		key.name = entry[1]
		key.icon_id = entry[2]
		key.label = entry[3]
		key.label_size = 18
		key.custom_minimum_size = _KEY_SIZE
		_keys.add_child(key)
	_dial.pressed.connect(func() -> void: dial_requested.emit(_world_id))
	_report.pressed.connect(submit_report)
	_plan.pressed.connect(func() -> void: plan_requested.emit(_world_id))
	return _keys


## A sheet of paper holding [param content] in a scroll, [param width] wide (0: fills).
func _page(content: Control, width: float) -> Control:
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override(&"panel", RecordFolderLook.paper(DeskPaint.SHEET, 22))
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if width > 0.0:
		sheet.custom_minimum_size.x = width
	else:
		sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	sheet.add_child(scroll)
	return sheet


func _show_visual(state: GameState, world_id: StringName) -> void:
	var has_photo: bool = state.probes.has_photo(world_id, "wide")
	var scene: WorldScene = SceneNow.of(state, world_id) if has_photo else null
	_drone_photo.visible = false
	_frame.visible = scene != null
	_no_photo.visible = scene == null
	if scene == null:
		return
	var code: String = AddressCode.of_world(world_id, state)
	var time: String = ClockPlate.time_text(_wide_photo_tick(state, world_id))
	if _drone_photo.show_photo(scene, DronePhotoRules.stamp(code, time)):
		_frame.visible = false
		return
	_frame.show_frame(MothFrameRules.params_for(scene), code, "")


func _on_drone_photo_shown() -> void:
	if _drone_photo.visible:
		_frame.visible = false


## The tick the Drone's wide photo of [param world_id] was taken.
func _wide_photo_tick(state: GameState, world_id: StringName) -> int:
	for photo: Dictionary in state.probes.photos:
		if photo["world_id"] == String(world_id) and photo["kind"] == "wide":
			return type_convert(photo["tick"], TYPE_INT)
	return state.clock.tick


func _set_shown(is_shown: bool) -> void:
	_empty.visible = not is_shown
	_folder.visible = is_shown
	_keys.visible = is_shown


## Enables **DIAL** while the Address Book holds the world's address; else greys it.
func _show_dial(world_id: StringName, state: GameState) -> void:
	var known: bool = WorldReportText.address_of(world_id, state) != null
	_dial.disabled = not known
	_dial.tooltip_text = &"" if known else &"RECORD_DIAL_NO_ADDRESS"


## Shows what a report on the world would pay now, lit amber; off with nothing new.
func _show_report(world_id: StringName, state: GameState) -> void:
	var lines: Array[ReportRules.Line] = ReportRules.due(state, world_id)
	var total: int = ReportRules.total_k(lines)
	_report.label = &"RECORD_REPORT"
	_report.corner = "" if total <= 0 else "+" + MoneyLabel.format_k(total)
	_report.tooltip_text = RecordReportText.hover(lines)
	_report.disabled = total <= 0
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
