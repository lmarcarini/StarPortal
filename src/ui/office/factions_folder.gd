class_name FactionsFolder
extends Control
## The Factions folder over the Office desk (M19-04): a manila folder with one tab per faction
## met (the Committee first), each with a swatch of the faction's accent. The left page holds
## the seal, the name and kind, the five-step standing scale, the temperament, what the standing
## means and the locations the faction holds (a click opens the location's folder); the right
## page its open requests and its dealings (FactionPagePaint). Esc closes ([signal closed]).
## Reads state only.
## Bible: docs/content/m19-factions-and-log.md section 3

## A location row asked for the folder of [param world_id].
signal record_requested(world_id: StringName)
## Esc closed the folder.
signal closed

## The folder, relative to the desk area; the tabs sit above it.
const FOLDER: Rect2 = Rect2(20, 66, 1384, 724)
const TAB: Vector2 = Vector2(220, 44)
## Where the first location row starts on the left page, and the row pitch.
const ROW_HEIGHT: float = 44.0

var _state: GameState = null
var _ids: Array[StringName] = []
var _current: StringName = &""
var _tabs: Array[Button] = []
var _rows: Array[Button] = []
var _row_key: String = ""


func _init() -> void:
	name = &"FactionsFolder"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		closed.emit()
		get_viewport().set_input_as_handled()


## Opens on [param faction_id] of [param state] (the first faction when empty or not met).
func open(state: GameState, faction_id: StringName = &"") -> void:
	visible = true
	_current = faction_id
	show_state(state)
	if not _tabs.is_empty():
		_tabs[maxi(0, _ids.find(_current))].grab_focus.call_deferred()


## Rereads [param state].
func show_state(state: GameState) -> void:
	_state = state
	var ids: Array[StringName] = FactionFolderRules.factions(state)
	if not ids.has(_current):
		_current = ids[0] if not ids.is_empty() else &""
	if ids != _ids:
		_ids = ids
		_rebuild_tabs()
	_rebuild_rows()
	queue_redraw()


## The faction whose page is open.
func get_current() -> StringName:
	return _current


## The tab buttons, left to right.
func get_tabs() -> Array[Button]:
	return _tabs.duplicate()


## The location rows of the open page, top to bottom.
func get_rows() -> Array[Button]:
	return _rows.duplicate()


## Opens the page of [param faction_id].
func choose(faction_id: StringName) -> void:
	if not _ids.has(faction_id):
		return
	_current = faction_id
	_rebuild_rows()
	queue_redraw()


func _rebuild_tabs() -> void:
	for tab: Button in _tabs:
		tab.queue_free()
	_tabs.clear()
	var room: float = DeskLayout.TABS_END - DeskLayout.TABS_X
	var pitch: float = minf(TAB.x + 8.0, room / maxf(1.0, _ids.size()))
	for i: int in _ids.size():
		var tab: Button = _invisible_button()
		tab.name = "Tab_" + String(_ids[i])
		tab.position = Vector2(DeskLayout.TABS_X + i * pitch, FOLDER.position.y - TAB.y)
		tab.size = Vector2(pitch - 8.0, TAB.y)
		tab.pressed.connect(choose.bind(_ids[i]))
		add_child(tab)
		_tabs.append(tab)


func _rebuild_rows() -> void:
	var ids: Array[StringName] = []
	if _state != null and not _current.is_empty():
		ids = FactionFolderRules.locations(_state, _current)
	var key: String = "%s:%s" % [_current, ids]
	if key == _row_key:
		return
	_row_key = key
	for row: Button in _rows:
		row.queue_free()
	_rows.clear()
	if _state == null or _current.is_empty():
		return
	var top: Vector2 = FactionPagePaint.locations_top(FOLDER, _state, _current)
	for world_id: StringName in ids:
		var row: Button = _invisible_button()
		row.name = "Location_" + String(world_id)
		row.position = top + Vector2(0, _rows.size() * ROW_HEIGHT)
		row.size = Vector2(FactionPagePaint.page_width(FOLDER), ROW_HEIGHT - 4)
		row.tooltip_text = LocationName.with_code(world_id, _state)
		row.pressed.connect(record_requested.emit.bind(world_id))
		var thumb := WorldThumb.new()
		thumb.custom_minimum_size = Vector2(56, 34)
		thumb.position = Vector2(0, 3)
		thumb.size = Vector2(56, 34)
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(thumb)
		thumb.show_world(world_id)
		add_child(row)
		_rows.append(row)


func _invisible_button() -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_ALL
	RefKeyLook.clear_boxes(button)
	for event: Signal in [
		button.mouse_entered, button.mouse_exited, button.focus_entered, button.focus_exited
	]:
		event.connect(queue_redraw)
	return button


func _draw() -> void:
	if _state == null or _current.is_empty():
		return
	for i: int in _tabs.size():
		FactionPagePaint.tab(
			self, Rect2(_tabs[i].position, _tabs[i].size), _state, _ids[i], _ids[i] == _current
		)
	DeskPaint.sheet(self, FOLDER, DeskPaint.MANILA)
	FactionPagePaint.left(self, FOLDER, _state, _current)
	FactionPagePaint.right(self, FOLDER, _state, _current)
	for row: Button in _rows:
		if row.has_focus(true) or row.is_hovered():
			draw_rect(Rect2(row.position, row.size).grow(2.0), DeskPaint.INK_DIM, false, 2.0)
