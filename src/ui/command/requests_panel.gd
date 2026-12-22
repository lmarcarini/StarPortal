class_name RequestsPanel
extends HBoxContainer
## The Finances folder's Requests tab: on the left sheet the requests grouped Offered, Active and
## Closed (the last 20), on the right sheet the chosen one's faction, text, status, objective,
## previews and, for an offer, Accept and Decline. Mouse, keyboard and gamepad (rows and
## buttons take focus). Reads state; only the two commands change it.
## Bible: docs/content/m4-core-systems.md section 4

## Closed requests listed.
const CLOSED_SHOWN: int = 20

var _simulation: Simulation = null
var _selected: int = -1
var _list := VBoxContainer.new()
var _detail_title: Label = RecordFolderLook.label(RefText.LABEL, 22, DeskPaint.INK, 1)
var _detail_text := Label.new()
var _accept := Button.new()
var _decline := Button.new()
var _empty := Label.new()


func _init() -> void:
	add_theme_constant_override(&"separation", TwoSheetFolder.COLUMN_GAP)
	add_child(_list_column())
	add_child(_detail_column())


## Connects the panel to [param simulation] and shows its requests.
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	_selected = -1
	refresh()


## Rebuilds the list and the detail from the state.
func refresh() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	if _simulation == null:
		return
	var state: GameState = _simulation.state
	var groups: Dictionary[StringName, Array] = {
		&"REQUESTS_OFFERED": [], &"REQUESTS_ACTIVE": [], &"REQUESTS_CLOSED": []
	}
	for index: int in range(state.requests.items.size() - 1, -1, -1):
		var record: RequestRecord = state.requests.items[index]
		match record.state:
			RequestRecord.RequestState.OFFERED:
				groups[&"REQUESTS_OFFERED"].append(record)
			RequestRecord.RequestState.ACTIVE:
				groups[&"REQUESTS_ACTIVE"].append(record)
			_:
				if groups[&"REQUESTS_CLOSED"].size() < CLOSED_SHOWN:
					groups[&"REQUESTS_CLOSED"].append(record)
	for key: StringName in groups:
		if groups[key].is_empty():
			continue
		_list.add_child(RecordFolderLook.caption(key))
		for record: RequestRecord in groups[key]:
			_list.add_child(_row(state, record))
	_empty.visible = state.requests.items.is_empty()
	if _selected < 0 and not state.requests.items.is_empty():
		_selected = state.requests.items[-1].uid
	_show_detail()


## Shows the request [param uid] in the detail.
func select(uid: int) -> void:
	_selected = uid
	_show_detail()


## Returns the request rows, in list order.
func get_rows() -> Array[Button]:
	var found: Array[Button] = []
	for child: Node in _list.get_children():
		if child is Button:
			found.append(child as Button)
	return found


## Returns the detail text.
func get_detail_text() -> String:
	return "%s\n%s" % [_detail_title.text, _detail_text.text]


## Returns the Accept button.
func get_accept_button() -> Button:
	return _accept


## Returns the Decline button.
func get_decline_button() -> Button:
	return _decline


## Returns the first control to focus: the first row, else Accept.
func get_first_focus() -> Control:
	var rows: Array[Button] = get_rows()
	return rows[0] if not rows.is_empty() else _accept


## The list's side: the grouped rows, scrolling, or the empty line.
func _list_column() -> ScrollContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 8)
	_empty.text = &"REQUESTS_EMPTY"
	_empty.add_theme_color_override(&"font_color", DeskPaint.INK_DIM)
	column.add_child(_empty)
	column.add_child(_list)
	var scroll: ScrollContainer = _scrolling(column)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return scroll


## The chosen request's side: its title, its text, scrolling, and an offer's two keys.
func _detail_column() -> VBoxContainer:
	var detail := VBoxContainer.new()
	detail.custom_minimum_size.x = TwoSheetFolder.COLUMN_WIDTH
	detail.add_theme_constant_override(&"separation", 10)
	for label: Label in [_detail_title, _detail_text]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_child(_detail_title)
	var scroll: ScrollContainer = _scrolling(_detail_text)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(scroll)
	_accept.text = &"REQUEST_ACCEPT"
	_accept.theme_type_variation = DeskTheme.AMBER_KEY
	_accept.pressed.connect(func() -> void: _submit(AcceptRequestCommand.new(_selected)))
	_decline.text = &"REQUEST_DECLINE"
	_decline.pressed.connect(func() -> void: _submit(DeclineRequestCommand.new(_selected)))
	detail.add_child(_accept)
	detail.add_child(_decline)
	return detail


static func _scrolling(content: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.add_child(content)
	return scroll


func _row(state: GameState, record: RequestRecord) -> Button:
	var def: RequestDef = state.request_defs.get(record.request)
	var row := Button.new()
	row.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.text = "%s  %s" % [RequestText.title(def, record), RequestText.status(state, def, record)]
	row.pressed.connect(select.bind(record.uid))
	return row


func _show_detail() -> void:
	var record: RequestRecord = null
	if _simulation != null:
		record = RequestRules.find(_simulation.state, _selected)
	var is_offer: bool = record != null and record.state == RequestRecord.RequestState.OFFERED
	_accept.visible = is_offer
	_decline.visible = is_offer
	_detail_title.text = ""
	_detail_text.text = ""
	if record == null:
		return
	var state: GameState = _simulation.state
	var def: RequestDef = state.request_defs.get(record.request)
	_detail_title.text = RequestText.title(def, record)
	var lines: Array[String] = []
	if def != null:
		lines.append(StoryText.name_of(def.faction))
		if not def.text_key.is_empty():
			lines.append(LocationName.fill(tr(def.text_key)))
	lines.append(RequestText.status(state, def, record))
	lines.append_array(RequestText.objective_lines(state, def))
	lines.append_array(RequestText.preview_lines(def))
	_detail_text.text = "\n".join(lines)


func _submit(command: Command) -> void:
	if _simulation != null:
		_simulation.submit(command)
		refresh()
