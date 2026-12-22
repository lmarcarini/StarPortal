class_name LogBook
extends Control
## The Log book over the Office desk (M19-05): a cloth-bound book with divider tabs (ALL, GATE,
## TEAMS, BASE, PEOPLE, FACTIONS, PAPERS, each with its count), one ruled page of entries
## newest first under day bands, and a FIND strip with the count shown at its foot. A location
## named in a line is a link to its folder; an entry's amber key opens its team report, its
## document or its location (a Drone photo). Only the rows in view are buttons, so a gamepad can
## step through the page and it scrolls along. Esc closes ([signal closed]). Reads state only.
## Bible: docs/content/m19-factions-and-log.md section 4

## A location in a line, or a Drone flight's PHOTO, asked for the folder of [param world_id].
signal record_requested(world_id: StringName)
## A team's return asked for its team report.
signal report_requested(entry: LogEntry)
## A received document asked to be read.
signal document_requested(document_id: StringName)
## Esc closed the book.
signal closed

## The book, relative to the desk area; the divider tabs sit above it.
const BOOK: Rect2 = Rect2(40, 66, 1000, 700)
const TAB: Vector2 = Vector2(134, 44)
## The page inside the cover, relative to the book.
const PAGE: Rect2 = Rect2(16, 16, 968, 606)
## Rows built beyond the page's edges, so focus can step onto them.
const _SPARE: float = 3.0 * LogBookPaint.ROW
const _WHEEL_STEP: float = 3.0 * LogBookPaint.ROW


## A day band or an entry at height [member y] of the page's content.
class Item:
	extends RefCounted
	var y: float = 0.0
	var height: float = LogBookPaint.ROW
	var day: int = -1
	var entry: LogEntry = null


var _state: GameState = null
var _group: StringName = &"all"
var _query: String = ""
var _items: Array[Item] = []
var _shown: Array[LogEntry] = []
var _counts: Dictionary[StringName, int] = {}
var _height: float = 0.0
var _scroll: float = 0.0
var _log_key: String = ""
var _tabs: Array[Button] = []
var _rows: Dictionary[LogEntry, Button] = {}
var _lines: Dictionary[LogEntry, LogBookLine] = {}
var _links: Dictionary[LogEntry, Rect2] = {}
var _search_texts: Dictionary = {}
var _page := Control.new()
var _find := LineEdit.new()


func _init() -> void:
	name = &"LogBook"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	LogBookParts.build_page(self, _page, Rect2(BOOK.position + PAGE.position, PAGE.size))
	_page.draw.connect(_draw_page)
	_page.gui_input.connect(_on_page_input)
	LogBookParts.build_find(self, _find, BOOK)
	_find.text_changed.connect(set_search)
	for i: int in LogBookRules.GROUPS.size():
		var tab: Button = LogBookParts.invisible_button(self)
		tab.name = "Tab_" + String(LogBookRules.GROUPS[i])
		tab.position = Vector2(BOOK.position.x + 10 + i * (TAB.x + 6), BOOK.position.y - TAB.y)
		tab.size = TAB
		tab.pressed.connect(choose.bind(LogBookRules.GROUPS[i]))
		add_child(tab)
		_tabs.append(tab)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		closed.emit()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _state != null:
		_search_texts.clear()
		_log_key = ""
		show_state(_state)


## Opens on [param group] of [param state] with the search cleared, at the newest entry.
func open(state: GameState, group: StringName = &"all") -> void:
	visible = true
	_group = group if LogBookRules.GROUPS.has(group) else &"all"
	_query = ""
	_find.text = ""
	_scroll = 0.0
	_log_key = ""
	show_state(state)
	_tabs[LogBookRules.GROUPS.find(_group)].grab_focus.call_deferred()


## Rereads [param state]: the page is laid out again when the log changed.
func show_state(state: GameState) -> void:
	_state = state
	_lines.clear()
	var entries: Array[LogEntry] = state.operations_log.entries
	var key: String = "%d:%d" % [entries.size(), entries[-1].tick if not entries.is_empty() else 0]
	if key != _log_key:
		_log_key = key
		_counts = LogBookRules.counts(state)
		_lay_out()
	_sync_rows()
	queue_redraw()
	_page.queue_redraw()


## Shows the entries of divider [param group].
func choose(group: StringName) -> void:
	if not LogBookRules.GROUPS.has(group) or _state == null:
		return
	_group = group
	_scroll = 0.0
	_lay_out()
	_sync_rows()
	queue_redraw()
	_page.queue_redraw()


## Shows only entries whose words (location names and codes included) hold [param text].
func set_search(text: String) -> void:
	_query = text
	if _find.text != text:
		_find.text = text
	if _state == null:
		return
	_scroll = 0.0
	_lay_out()
	_sync_rows()
	queue_redraw()
	_page.queue_redraw()


## Does what the key of [param entry] says (else opens the location its line names).
func activate(entry: LogEntry) -> void:
	var line: LogBookLine = line_of(entry)
	match line.open:
		LogBookRules.OPEN_REPORT:
			report_requested.emit(entry)
		LogBookRules.OPEN_READ:
			document_requested.emit(StringName(str(entry.args.get("document_id", ""))))
		LogBookRules.OPEN_PHOTO:
			record_requested.emit(entry.world_id)
		_:
			if not line.world_id.is_empty():
				record_requested.emit(line.world_id)


## The divider shown.
func get_group() -> StringName:
	return _group


## How many entries each divider holds.
func get_counts() -> Dictionary[StringName, int]:
	return _counts.duplicate()


## The entries shown, newest first.
func get_entries() -> Array[LogEntry]:
	return _shown.duplicate()


## The worded line of [param entry].
func line_of(entry: LogEntry) -> LogBookLine:
	if not _lines.has(entry):
		var line: LogBookLine = LogBookLine.of(entry, _state)
		line.lay_out(LogBookPaint.text_width(PAGE.size.x, line))
		_lines[entry] = line
	return _lines[entry]


## The divider tab buttons, left to right.
func get_tabs() -> Array[Button]:
	return _tabs.duplicate()


## The rows built (those in view and a few beyond), top to bottom.
func get_rows() -> Array[Button]:
	var out: Array[Button] = []
	for item: Item in _items:
		if item.entry != null and _rows.has(item.entry):
			out.append(_rows[item.entry])
	return out


## The FIND field.
func get_find_field() -> LineEdit:
	return _find


## "34 entries".
func get_count_text() -> String:
	return tr(&"LOG_COUNT_ONE" if _shown.size() == 1 else &"LOG_COUNT").format(
		{"count": _shown.size()}
	)


## The page's message when no entry shows, else "".
func get_empty_text() -> String:
	if not _shown.is_empty() or _state == null:
		return ""
	return tr(&"LOG_EMPTY" if _state.operations_log.entries.is_empty() else &"LOG_EMPTY_FILTERED")


## The page's scroll, in pixels from the top.
func get_scroll() -> float:
	return _scroll


## Scrolls the page so [param entry]'s row is in view.
func scroll_to(entry: LogEntry) -> void:
	for item: Item in _items:
		if item.entry != entry:
			continue
		var top: float = item.y - (LogBookPaint.HEAD if _is_after_band(item) else 0.0)
		if top < _scroll:
			_set_scroll(top)
		elif item.y + item.height > _scroll + PAGE.size.y:
			_set_scroll(item.y + item.height - PAGE.size.y)
		return


func _lay_out() -> void:
	_shown = LogBookRules.entries(_state, _group, _query, _search_texts)
	_items.clear()
	var y: float = 0.0
	var day: int = -1
	for entry: LogEntry in _shown:
		if LogBookRules.day_of(entry.tick) != day:
			day = LogBookRules.day_of(entry.tick)
			var band := Item.new()
			band.y = y
			band.day = day
			_items.append(band)
			y += LogBookPaint.HEAD
		var row := Item.new()
		row.y = y
		row.entry = entry
		row.height = LogBookPaint.ROW * line_of(entry).rows
		_items.append(row)
		y += row.height
	_height = y
	_scroll = clampf(_scroll, 0.0, maxf(0.0, _height - PAGE.size.y))


## Builds a button for every entry in view (and a few beyond) and drops the others, the
## focused one kept; links Up and Down between them.
func _sync_rows() -> void:
	var wanted: Array[LogEntry] = []
	for item: Item in _items:
		if item.entry == null:
			continue
		if item.y + item.height < _scroll - _SPARE or item.y > _scroll + PAGE.size.y + _SPARE:
			continue
		wanted.append(item.entry)
	for entry: LogEntry in _rows.keys():
		if not wanted.has(entry) and not _rows[entry].has_focus():
			_rows[entry].queue_free()
			_rows.erase(entry)
	for item: Item in _items:
		if item.entry != null and wanted.has(item.entry) and not _rows.has(item.entry):
			_rows[item.entry] = _make_row(item.entry)
		if _rows.has(item.entry):
			_rows[item.entry].position = Vector2(0, item.y - _scroll)
			_rows[item.entry].size = Vector2(PAGE.size.x, item.height)
	LogBookParts.link_rows(get_rows(), _tabs[LogBookRules.GROUPS.find(_group)], _find)


func _make_row(entry: LogEntry) -> Button:
	var row: Button = LogBookParts.invisible_button(_page)
	row.name = "Row_%d" % _rows.size()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.size = Vector2(PAGE.size.x, LogBookPaint.ROW)
	row.pressed.connect(activate.bind(entry))
	row.focus_entered.connect(scroll_to.bind(entry))
	row.gui_input.connect(_on_row_input.bind(entry))
	var line: LogBookLine = line_of(entry)
	if line.address != null:
		LogBookParts.add_strip(row, line)
	_page.add_child(row)
	return row


func _set_scroll(value: float) -> void:
	var next: float = clampf(value, 0.0, maxf(0.0, _height - PAGE.size.y))
	if is_equal_approx(next, _scroll):
		return
	_scroll = next
	_sync_rows()
	_page.queue_redraw()


func _is_after_band(item: Item) -> bool:
	var index: int = _items.find(item)
	return index > 0 and _items[index - 1].entry == null


func _on_page_input(event: InputEvent) -> void:
	var wheel := event as InputEventMouseButton
	if wheel == null or not wheel.pressed:
		return
	if wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_set_scroll(_scroll + _WHEEL_STEP)
	elif wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
		_set_scroll(_scroll - _WHEEL_STEP)
	else:
		return
	_page.accept_event()


## A click on the location's name opens its folder, whatever the row's key does.
func _on_row_input(event: InputEvent, entry: LogEntry) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var link: Rect2 = _links.get(entry, Rect2())
	var line: LogBookLine = line_of(entry)
	if (
		line.unnamed
		or line.world_id.is_empty()
		or not link.has_point(click.position + _rows[entry].position)
	):
		return
	_rows[entry].accept_event()
	record_requested.emit(line.world_id)


func _draw() -> void:
	if _state == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35))
	for i: int in _tabs.size():
		var group: StringName = LogBookRules.GROUPS[i]
		var rect: Rect2 = Rect2(_tabs[i].position, _tabs[i].size)
		var count: int = _counts.get(group, 0)
		LogBookPaint.tab(self, rect, group, count, group == _group)
	LogBookPaint.cover(self, BOOK)
	RefText.make(RefText.LABEL, 17, DeskPaint.SHEET, 1.0).draw(
		self,
		Vector2(BOOK.end.x - 22.0, _find.position.y + _find.size.y * 0.5),
		get_count_text().to_upper(),
		"rm"
	)


func _draw_page() -> void:
	LogBookPaint.paper(_page, _page.size, _scroll)
	_links.clear()
	for item: Item in _items:
		var y: float = item.y - _scroll
		if y + item.height < 0.0 or y > _page.size.y:
			continue
		if item.entry == null:
			LogBookPaint.day_band(_page, y, _page.size.x, item.day)
			continue
		var rect: Rect2 = Rect2(0, y, _page.size.x, item.height)
		var line: LogBookLine = line_of(item.entry)
		_links[item.entry] = LogBookPaint.entry(_page, rect, item.entry, line)
		var row: Button = _rows.get(item.entry)
		var hot: bool = row != null and (row.has_focus(true) or row.is_hovered())
		var first: Rect2 = Rect2(rect.position, Vector2(rect.size.x, LogBookPaint.ROW))
		LogBookPaint.open_key(_page, LogBookPaint.key_rect(first), line.open, hot)
		if hot:
			_page.draw_rect(rect.grow(-2.0), DeskPaint.INK_DIM, false, 2.0)
	var empty: String = get_empty_text()
	if not empty.is_empty():
		LogBookPaint.line_text().tinted(DeskPaint.INK_DIM).draw(
			_page, Vector2(LogBookPaint.TEXT_X, LogBookPaint.ROW * 0.5), empty, "lm"
		)
	LogBookParts.scroll_bar(_page, _scroll, _height)
