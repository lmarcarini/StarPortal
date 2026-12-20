class_name WorldsSection
extends HBoxContainer
## The Archive's Worlds section: every known world (state not UNKNOWN) as a row with the record's
## name (the player's, else "Unnamed location"), its address code and its state (never the world's
## authored name), beside the location record of the chosen
## world (LocationRecordPanel, M11-06). It refreshes when a world's state or a report fact rises, or
## it is renamed or reported on (also while paused), and whenever it is shown. Mouse: click a row.
## Gamepad: D-pad through the rows, A opens the record, Right reaches **DIAL**, then REPORT and
## **PLAN TRIP**. **PLAN TRIP** and **DIAL** re-emit as [signal plan_requested] and
## [signal dial_requested]. Reads state only (the record submits a rename and a report).
## Bible: docs/content/m3-beyond-the-ring.md section 7 (gamepad: Worlds),
## docs/content/location-record.md section 5 (the record)

## Emitted when the record's **Plan expedition** is pressed, with its world.
signal plan_requested(world_id: StringName)
## Emitted when the record's **Dial** is pressed, with its world.
signal dial_requested(world_id: StringName)

const _LIST_WIDTH: float = 300.0

var _simulation: Simulation = null
var _rows: Array[Button] = []
var _ids: Array[StringName] = []
var _refresh_queued: bool = false
var _above: Control = null
var _rows_box: VBoxContainer = VBoxContainer.new()
var _empty: Label = Label.new()
var _report: LocationRecordPanel = LocationRecordPanel.new()


func _init() -> void:
	add_theme_constant_override(&"separation", 8)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = _LIST_WIDTH
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_empty.text = &"WORLD_LIST_EMPTY"
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_empty)
	_rows_box.add_theme_constant_override(&"separation", 2)
	column.add_child(_rows_box)
	scroll.add_child(column)
	add_child(scroll)
	add_child(_report)
	_report.plan_requested.connect(
		func(world_id: StringName) -> void: plan_requested.emit(world_id)
	)
	_report.dial_requested.connect(
		func(world_id: StringName) -> void: dial_requested.emit(world_id)
	)
	visibility_changed.connect(_on_visibility_changed)


func _enter_tree() -> void:
	EventBus.world_status_changed.connect(_on_world_status_changed)
	EventBus.world_fact_raised.connect(_on_world_fact_raised)
	EventBus.world_renamed.connect(_on_world_renamed)
	EventBus.world_reported.connect(_on_world_reported)


func _exit_tree() -> void:
	EventBus.world_status_changed.disconnect(_on_world_status_changed)
	EventBus.world_fact_raised.disconnect(_on_world_fact_raised)
	EventBus.world_renamed.disconnect(_on_world_renamed)
	EventBus.world_reported.disconnect(_on_world_reported)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


## Connects the section to [param simulation]; no world is open.
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	_report.setup(simulation)
	refresh()


## Up from the first row goes to [param above] (the section tabs).
func link_up(above: Control) -> void:
	_above = above
	_link_rows()


## Rebuilds the rows from the state and re-reads the open report.
func refresh() -> void:
	_refresh_queued = false
	if _simulation == null:
		return
	var state: GameState = _simulation.state
	var ids: Array[StringName] = WorldReportText.known_world_ids(state)
	if ids != _ids:
		_rebuild(ids)
	for index: int in _ids.size():
		_rows[index].text = _row_text(_ids[index])
		_rows[index].set_pressed_no_signal(_ids[index] == _report.get_world_id())
	_empty.visible = _ids.is_empty()
	if not _report.get_world_id().is_empty():
		_report.show_world(_report.get_world_id(), state)


## Opens the report of [param world_id]; a world the base does not know is ignored.
func open_world(world_id: StringName) -> void:
	if _simulation == null or not _ids.has(world_id):
		return
	_report.show_world(world_id, _simulation.state)
	for index: int in _ids.size():
		_rows[index].set_pressed_no_signal(_ids[index] == world_id)
	_link_rows()


## Returns the rows, in listing order.
func get_rows() -> Array[Button]:
	return _rows


## Returns the world ids of the rows, in listing order.
func get_world_ids() -> Array[StringName]:
	return _ids


## Returns the location record panel.
func get_report() -> LocationRecordPanel:
	return _report


## The open world's row, else the first row; null with no worlds.
func get_first_focus() -> Control:
	var index: int = _ids.find(_report.get_world_id())
	if index >= 0:
		return _rows[index]
	return null if _rows.is_empty() else _rows[0]


func _rebuild(ids: Array[StringName]) -> void:
	for row: Button in _rows:
		_rows_box.remove_child(row)
		row.queue_free()
	_rows.clear()
	_ids = ids.duplicate()
	for world_id: StringName in _ids:
		var row := Button.new()
		row.toggle_mode = true
		row.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.pressed.connect(open_world.bind(world_id))
		_rows_box.add_child(row)
		_rows.append(row)
	if not _ids.has(_report.get_world_id()):
		_report.clear()
	_link_rows()


func _row_text(world_id: StringName) -> String:
	var state: GameState = _simulation.state
	var world: String = (
		tr(&"RECORD_ROW_NAMED")
		. format(
			{
				"name": RecordText.title(state, world_id),
				"world": AddressCode.of_world(world_id, state),
			}
		)
	)
	return (
		tr(&"WORLD_ROW")
		. format(
			{
				"world": world,
				"status": WorldReportText.status_name(state.worlds.status_of(world_id)),
			}
		)
	)


## Rows step Up/Down; Up from the first reaches the tabs; Right from any row reaches the
## record's **Dial** while a record is open, and Left from **Dial** returns to the open row.
func _link_rows() -> void:
	var dial: Control = _report.get_first_focus()
	var plan_key: Button = _report.get_plan_button()
	var open_row: Control = get_first_focus()
	for index: int in _rows.size():
		var row: Button = _rows[index]
		row.focus_neighbor_top = NodePath()
		if index == 0 and _above != null:
			row.focus_neighbor_top = row.get_path_to(_above)
		var right: Control = dial if dial.visible else row
		row.focus_neighbor_right = row.get_path_to(right)
		row.focus_neighbor_left = row.get_path_to(row)
	if open_row != null:
		dial.focus_neighbor_left = dial.get_path_to(open_row)
	var report_key: Button = _report.get_report_button()
	dial.focus_neighbor_right = dial.get_path_to(report_key)
	report_key.focus_neighbor_left = report_key.get_path_to(dial)
	report_key.focus_neighbor_right = report_key.get_path_to(plan_key)
	plan_key.focus_neighbor_left = plan_key.get_path_to(report_key)
	plan_key.focus_neighbor_right = plan_key.get_path_to(plan_key)


func _queue_refresh() -> void:
	if not _refresh_queued:
		_refresh_queued = true
		refresh.call_deferred()


func _on_world_status_changed(_world_id: StringName, _status: int) -> void:
	_queue_refresh()


func _on_world_fact_raised(_world_id: StringName, _fact: int, _confidence: int) -> void:
	_queue_refresh()


func _on_world_renamed(_world_id: StringName) -> void:
	_queue_refresh()


func _on_world_reported(_world_id: StringName, _amount_k: int, _count: int) -> void:
	_queue_refresh()


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		refresh()
