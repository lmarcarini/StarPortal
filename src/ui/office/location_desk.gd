class_name LocationDesk
extends Control
## A location's folder open on the Office desk (M18-07, docs/content/m18-simple-record.md
## section 7): folder tabs along the top hold the pinned locations and the last opened ones (at
## most [constant MAX_TABS]; a tab shows the Drone photo and the name or code), over the open
## folder (LocationRecordPanel) with its keys beside it. A tab opens its location; Esc closes
## the folder ([signal closed]). It re-reads the state when a world's status, fact, name or
## report changes (also while paused). The folder's DIAL and PLAN TRIP re-emit. Reads state; the
## folder submits the rename and the report.
## Bible: docs/content/m18-simple-record.md sections 3 and 7

## Asks to plan a trip to [param world_id].
signal plan_requested(world_id: StringName)
## Asks to dial [param world_id].
signal dial_requested(world_id: StringName)
## Esc closed the folder.
signal closed

## Most folder tabs.
const MAX_TABS: int = 6
const _TAB: Vector2 = Vector2(128, 46)

var _simulation: Simulation = null
var _recent: Array[StringName] = []
var _tabs: Array[FolderTab] = []
var _tab_row: HBoxContainer = HBoxContainer.new()
var _record: LocationRecordPanel = LocationRecordPanel.new()
var _refresh_queued: bool = false


func _init() -> void:
	name = &"LocationDesk"
	_tab_row.position = Vector2(DeskLayout.TABS_X, 0)
	_tab_row.add_theme_constant_override(&"separation", 6)
	add_child(_tab_row)
	add_child(_record)
	_record.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_record.offset_top = _TAB.y - 6
	_record.offset_bottom = -18
	_record.plan_requested.connect(plan_requested.emit)
	_record.dial_requested.connect(dial_requested.emit)
	resized.connect(_layout)
	hide()


func _enter_tree() -> void:
	for event: Signal in events():
		event.connect(_queue_refresh)


func _exit_tree() -> void:
	for event: Signal in events():
		event.disconnect(_queue_refresh)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		closed.emit()
		get_viewport().set_input_as_handled()


## Reads [param simulation].
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	_record.setup(simulation)


## Opens the folder of [param world_id] and puts it first among the recent tabs.
func open_world(world_id: StringName) -> void:
	if _simulation == null:
		return
	_recent.erase(world_id)
	_recent.push_front(world_id)
	_recent = _recent.slice(0, MAX_TABS)
	show()
	_record.show_world(world_id, _simulation.state)
	_show_tabs(_simulation.state)
	_record.get_first_focus().grab_focus.call_deferred()


## Re-reads the state.
func refresh() -> void:
	if _simulation == null or not visible or _shown().is_empty():
		return
	_record.show_world(_shown(), _simulation.state)
	_show_tabs(_simulation.state)


## The folder.
func get_record() -> LocationRecordPanel:
	return _record


## The folder tabs, in order.
func get_tabs() -> Array[FolderTab]:
	return _tabs


## The locations on the tabs: pinned first, then the last opened, at most [constant MAX_TABS].
static func tab_worlds(state: GameState, recent: Array[StringName]) -> Array[StringName]:
	var found: Array[StringName] = []
	for world_id: StringName in LocationIndexRules.known(state):
		if LocationIndexRules.is_pinned(state, world_id):
			found.append(world_id)
	found.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for world_id: StringName in recent:
		if not found.has(world_id):
			found.append(world_id)
	return found.slice(0, MAX_TABS)


## The state changes the open folder follows (also while paused).
static func events() -> Array[Signal]:
	return [
		EventBus.world_status_changed,
		EventBus.world_fact_raised,
		EventBus.world_renamed,
		EventBus.world_reported,
	]


func _queue_refresh(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	if not _refresh_queued:
		_refresh_queued = true
		_refresh_later.call_deferred()


func _refresh_later() -> void:
	_refresh_queued = false
	refresh()


func _shown() -> StringName:
	return _record.get_world_id()


func _show_tabs(state: GameState) -> void:
	var worlds: Array[StringName] = tab_worlds(state, _recent)
	for tab: FolderTab in _tabs:
		_tab_row.remove_child(tab)
		tab.queue_free()
	_tabs.clear()
	for world_id: StringName in worlds:
		var tab := FolderTab.new()
		tab.custom_minimum_size = _TAB
		tab.show_world(state, world_id, world_id == _shown())
		tab.pressed.connect(_open_tab.bind(world_id))
		_tab_row.add_child(tab)
		_tabs.append(tab)


func _open_tab(world_id: StringName) -> void:
	_recent.erase(world_id)
	_recent.push_front(world_id)
	_record.show_world(world_id, _simulation.state)
	_show_tabs(_simulation.state)


func _layout() -> void:
	_tab_row.size = Vector2(size.x - DeskLayout.TABS_X, _TAB.y)
