class_name CommandView
extends GameView
## The Finances folder (docs/content/m27-daily-rhythm.md section 4), opened from the ledger on the
## Office desk and the top bar's funds: a manila folder on the desk (DeskBackdrop,
## TwoSheetFolder) with two divider tabs. Finances: the [CommandBoard] (funds, money lines,
## trend, warnings) on the left sheet and the [CommandPanel] (funding summary, or a money
## line's breakdown) on the right. Requests: the [RequestsPanel] (m4-core-systems.md section 4).
## (A), Enter or a click on a money line opens its breakdown; (B) or Esc closes it, then goes
## back to the desk. Reads state only, and rereads it on every money, staff and room event, on
## each settlement, on showing and on a locale change, so it stays right while paused. The
## title gains "(!)" while an offer has not been seen in Requests.
## Bible: docs/content/m27-daily-rhythm.md section 4

## Another drawer was opened, or &"" to go back to the desk (the DESK key, Esc).
signal drawer_requested(drawer: StringName)

## Sub-tab ids for [method show_sub_tab].
const FINANCES_ID: StringName = &"finances"
const REQUESTS_ID: StringName = &"requests"
## The tabs, in order.
const OVERVIEW: int = 0
const REQUESTS: int = 1

var backdrop := DeskBackdrop.new()

var _simulation: Simulation = null
## Index of the money line whose breakdown is shown, or -1.
var _breakdown: int = -1
## Highest request uid seen in the Requests sub-tab.
var _seen_uid: int = -1
var _folder := TwoSheetFolder.new()
var _tabs := TabBar.new()
var _requests := RequestsPanel.new()

@onready var _stack: VBoxContainer = %Stack
@onready var _columns: HBoxContainer = %Columns
@onready var _board: CommandBoard = %Board
@onready var _panel: CommandPanel = %Panel


func _ready() -> void:
	theme = DeskTheme.paper()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	add_child(_folder)
	move_child(_stack, -1)
	_stack.add_child(TwoSheetFolder.tab_strip(_tabs))
	_stack.move_child(_stack.get_child(-1), 0)
	_tabs.add_tab()
	_tabs.add_tab()
	_tabs.tab_changed.connect(_show_page)
	_columns.add_theme_constant_override(&"separation", TwoSheetFolder.COLUMN_GAP)
	_panel.custom_minimum_size.x = TwoSheetFolder.COLUMN_WIDTH
	_requests.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stack.add_child(_requests)
	_board.line_activated.connect(open_breakdown)
	_panel.close_pressed.connect(close_breakdown)
	backdrop.drawer_requested.connect(drawer_requested.emit)
	visibility_changed.connect(_on_visibility_changed)
	resized.connect(_layout)
	_layout()
	_show_page(OVERVIEW)


func _enter_tree() -> void:
	_connect_events(true)


func _exit_tree() -> void:
	_connect_events(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


## Reads [param simulation]'s money and Committee.
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	_breakdown = -1
	_seen_uid = -1
	backdrop.setup(simulation)
	_requests.setup(simulation)
	refresh()


func get_default_focus() -> Control:
	if _requests.visible:
		var requests: Array[Button] = _requests.get_rows()
		return requests[0] if not requests.is_empty() else _tabs
	var rows: Array[CommandRow] = _board.line_rows()
	return rows[0] if not rows.is_empty() else _tabs


func get_title_key() -> StringName:
	return &"COMMAND_TITLE"


## The title, with "(!)" while an offer is new.
func get_tab_title() -> String:
	var title: String = tr(get_title_key())
	if has_new_offer():
		return tr(&"COMMAND_TITLE_NEW").format({"title": title})
	return title


## True while an offered request has not been seen in Requests.
func has_new_offer() -> bool:
	if _simulation == null:
		return false
	for record: RequestRecord in _simulation.state.requests.items:
		if record.state == RequestRecord.RequestState.OFFERED and record.uid > _seen_uid:
			return true
	return false


## Shows the Requests sub-tab ([param on]) or the Overview.
func show_requests(on: bool) -> void:
	show_subtab(REQUESTS if on else OVERVIEW)


## Shows the sub-tab [param id]: finances or requests (the top bar's funds open
## a request alert opens Requests).
func show_sub_tab(id: StringName) -> void:
	match id:
		REQUESTS_ID:
			show_subtab(REQUESTS)
		_:
			show_subtab(OVERVIEW)


## Shows sub-tab [param index]: OVERVIEW (Finances) or REQUESTS.
func show_subtab(index: int) -> void:
	_tabs.current_tab = index
	_show_page(index)


## Returns the Requests panel.
func get_requests() -> RequestsPanel:
	return _requests


## Returns the divider tabs, Finances and Requests.
func get_tabs() -> TabBar:
	return _tabs


func _show_page(index: int) -> void:
	_columns.visible = index == OVERVIEW
	_requests.visible = index == REQUESTS
	if index == REQUESTS:
		_mark_seen()
		_requests.refresh()


func _layout() -> void:
	var folder: Rect2 = DeskBackdrop.folder(size.x)
	_folder.position = folder.position
	_folder.size = folder.size
	DeskLayout.place(_stack, TwoSheetFolder.content(size.x))


func _mark_seen() -> void:
	if _simulation == null:
		return
	for record: RequestRecord in _simulation.state.requests.items:
		_seen_uid = maxi(_seen_uid, record.uid)
	title_changed.emit()


## Returns the board, for tests.
func get_board() -> CommandBoard:
	return _board


## Returns the side panel, for tests.
func get_panel() -> CommandPanel:
	return _panel


## Rereads everything from the simulation; a shown breakdown stays while its line does.
func refresh() -> void:
	if _simulation == null or not is_node_ready():
		return
	_tabs.set_tab_title(OVERVIEW, tr(&"COMMAND_SUBTAB_FINANCES"))
	_tabs.set_tab_title(REQUESTS, tr(&"COMMAND_SUBTAB_REQUESTS"))
	_board.show_state(_simulation.state)
	if _breakdown >= _board.lines().size():
		_breakdown = -1
	if _breakdown < 0:
		_panel.show_summary(_simulation.state)
	else:
		_show_breakdown()
	_board.mark(_breakdown)


## Shows the breakdown of money line [param index] in the side panel.
func open_breakdown(index: int) -> void:
	if _simulation == null or index < 0 or index >= _board.lines().size():
		return
	_breakdown = index
	_board.mark(index)
	_show_breakdown()


## Closes the breakdown, back to the Committee summary, and focuses its line.
func close_breakdown() -> void:
	var index: int = _breakdown
	_breakdown = -1
	refresh()
	var rows: Array[CommandRow] = _board.line_rows()
	if index >= 0 and index < rows.size():
		rows[index].grab_focus()


func _show_breakdown() -> void:
	var state: GameState = _simulation.state
	var line: CommandLine = _board.lines()[_breakdown]
	_panel.show_breakdown(CommandText.line_name(state, line), CommandText.breakdown(state, line))


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _breakdown >= 0 and _columns.visible:
		close_breakdown()
	else:
		drawer_requested.emit(&"")


func _connect_events(on: bool) -> void:
	var signals: Array[Signal] = [
		EventBus.budget_changed,
		EventBus.day_started,
		EventBus.committee_warning,
		EventBus.staff_changed,
		EventBus.staff_arrived,
		EventBus.room_built,
		EventBus.room_demolished,
		EventBus.power_allocation_changed,
		EventBus.research_done,
		EventBus.request_offered,
		EventBus.request_changed,
		EventBus.alignment_changed,
		EventBus.faction_met,
	]
	for event: Signal in signals:
		if on:
			event.connect(_on_event)
		else:
			event.disconnect(_on_event)


func _on_event(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	title_changed.emit()
	if is_visible_in_tree():
		refresh()
		if _requests.visible:
			_requests.refresh()


## Events are skipped while the tab is hidden, so showing it rereads everything.
func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		refresh()
