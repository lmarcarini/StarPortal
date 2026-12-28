class_name CommandView
extends GameView
## The Finances folder (docs/content/m27-daily-rhythm.md section 4), opened from the ledger on the
## Office desk and the readings' funds: a manila folder on the desk (DeskBackdrop,
## TwoSheetFolder) with the [CommandBoard] (funds, money lines, trend, warnings) on the left
## sheet and the [CommandPanel] (funding summary, or a money line's breakdown) on the right.
## Requests are on the desk's rail and board, and offers in the call and the wire.
## (A), Enter or a click on a money line opens its breakdown; (B) or Esc closes it, then goes
## back to the desk. Reads state only, and rereads it on every money, staff and room event, on
## each settlement, on showing and on a locale change, so it stays right while paused.
## Bible: docs/content/m27-daily-rhythm.md section 4

## Another section was opened, or &"" to go back to the desk (the DESK key, Esc).
signal drawer_requested(drawer: StringName)

var backdrop := DeskBackdrop.new()

var _simulation: Simulation = null
## Index of the money line whose breakdown is shown, or -1.
var _breakdown: int = -1
var _folder := TwoSheetFolder.new()

@onready var _columns: HBoxContainer = %Columns
@onready var _board: CommandBoard = %Board
@onready var _panel: CommandPanel = %Panel


func _ready() -> void:
	theme = DeskTheme.paper()
	backdrop.tabs.current = &"finances"
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	_folder.title_key = &"COMMAND_HEADING"
	add_child(_folder)
	move_child(_columns, -1)
	_columns.add_theme_constant_override(&"separation", TwoSheetFolder.COLUMN_GAP)
	_panel.custom_minimum_size.x = TwoSheetFolder.COLUMN_WIDTH
	_board.line_activated.connect(open_breakdown)
	_panel.close_pressed.connect(close_breakdown)
	backdrop.drawer_requested.connect(_on_drawer)
	visibility_changed.connect(_on_visibility_changed)
	resized.connect(_layout)
	_layout()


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
	backdrop.setup(simulation)
	refresh()


func get_default_focus() -> Control:
	var rows: Array[CommandRow] = _board.line_rows()
	return rows[0] if not rows.is_empty() else backdrop.desk_key


func get_title_key() -> StringName:
	return &"COMMAND_TITLE"


## The Finances are the section open already.
func _on_drawer(section: StringName) -> void:
	if section != &"finances":
		drawer_requested.emit(section)


func _layout() -> void:
	var folder: Rect2 = DeskBackdrop.folder(size.x)
	_folder.position = folder.position
	_folder.size = folder.size
	DeskLayout.place(_columns, TwoSheetFolder.sheets(size.x))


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
	if _breakdown >= 0:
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
	if is_visible_in_tree():
		refresh()


## Events are skipped while the tab is hidden, so showing it rereads everything.
func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		refresh()
