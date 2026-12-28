class_name PersonnelBoard
extends VBoxContainer
## The left side of the Personnel folder (docs/content/m26-staff-and-money.md section 6): the
## Roster and Candidates (4) divider tabs on the folder's edge, then on the sheet the header
## ("PERSONNEL  Staff 5 · Beds 5/6 · Salaries $5k a day"), the filter keys and the list of the
## shown tab, one [PersonnelRow] per person or candidate the filter keeps. The list scrolls past
## nine rows.
## Bible: docs/content/m26-staff-and-money.md section 6

## Emitted when a row takes focus.
signal row_chosen(id: StringName)
## Emitted on (A) or Enter on a row.
signal row_activated(id: StringName)
## Emitted when the other sub-tab is shown.
signal page_changed(page: Page)
## Emitted when another filter key is chosen.
signal filter_changed

## The two sub-tabs.
enum Page { ROSTER, CANDIDATES }

## Dot after the Candidates sub-tab title while a candidate has arrived unseen.
const DOT: String = " •"

## True while a candidate arrived since the Candidates sub-tab was last shown.
var new_candidates: bool = false

var _title: Label = RecordFolderLook.label(RefText.LABEL, 28, DeskPaint.INK, 3)
var _summary: Label = RecordFolderLook.label(RefText.LABEL_MEDIUM, 18, DeskPaint.INK_DIM)
var _filters := PersonnelFilters.new()
var _tabs: TabBar = TabBar.new()
var _scroll: ScrollContainer = ScrollContainer.new()
var _list: VBoxContainer = VBoxContainer.new()
var _rows: Array[PersonnelRow] = []


func _init() -> void:
	add_theme_constant_override(&"separation", 8)
	_add_tabs()
	_add_header()
	_filters.picked.connect(filter_changed.emit)
	add_child(_filters)
	add_child(RecordFolderLook.rule())
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 0)
	_scroll.add_child(_list)
	add_child(_scroll)


## Shows [param state]: the header, the sub-tab titles (a dot on Candidates while
## [member new_candidates]) and the shown page's rows.
func show_state(state: GameState) -> void:
	_title.text = tr(&"STAFF_HEADING")
	_summary.text = PersonnelText.header(state)
	_tabs.set_tab_title(Page.ROSTER, tr(&"STAFF_TAB_ROSTER"))
	var count: int = state.recruitment.candidates.size()
	var title: String = tr(&"STAFF_TAB_CANDIDATES").format({"n": count})
	_tabs.set_tab_title(Page.CANDIDATES, title + (DOT if new_candidates else ""))
	if get_page() == Page.ROSTER:
		_filters.count_people(state, state.staff.people)
		var people: Array[PersonState] = _filters.keep_people(state, state.staff.people)
		_show_rows(people.size())
		for index: int in _rows.size():
			_rows[index].show_person(state, people[index])
	else:
		_filters.count_candidates(state.recruitment.candidates)
		var kept: Array[CandidateState] = _filters.keep_candidates(state.recruitment.candidates)
		_show_rows(kept.size())
		for index: int in _rows.size():
			_rows[index].show_candidate(state, kept[index])


## The sub-tab shown.
func get_page() -> Page:
	return maxi(0, _tabs.current_tab) as Page


## Shows sub-tab [param page].
func show_page(page: Page) -> void:
	_tabs.current_tab = page


## Shows the other sub-tab (Y).
func toggle_page() -> void:
	show_page(Page.CANDIDATES if get_page() == Page.ROSTER else Page.ROSTER)


## Returns the rows shown, top to bottom.
func rows() -> Array[PersonnelRow]:
	return _rows.duplicate()


## Returns the row of [param id], or null.
func row_of(id: StringName) -> PersonnelRow:
	for row: PersonnelRow in _rows:
		if row.id == id:
			return row
	return null


## Marks the row of [param id] as the one whose file is open.
func mark(id: StringName) -> void:
	for row: PersonnelRow in _rows:
		row.selected = row.id == id


## Returns the filter keys.
func get_filters() -> PersonnelFilters:
	return _filters


## Returns the sub-tab bar.
func get_tabs() -> TabBar:
	return _tabs


## Returns the header's lines: title and summary.
func header() -> Array[String]:
	return [_title.text, _summary.text]


## Returns the sub-tab titles.
func tab_titles() -> Array[String]:
	return [_tabs.get_tab_title(0), _tabs.get_tab_title(1)]


## Keeps [param count] rows, adding or freeing rows at the end; focus stays on a kept row.
func _show_rows(count: int) -> void:
	while _rows.size() > count:
		var row: PersonnelRow = _rows.pop_back()
		_list.remove_child(row)
		row.queue_free()
	while _rows.size() < count:
		var row := PersonnelRow.new()
		row.chosen.connect(row_chosen.emit)
		row.activated.connect(row_activated.emit)
		_list.add_child(row)
		_rows.append(row)


## The divider tabs, standing on the folder's top edge clear of the DESK key.
func _add_tabs() -> void:
	_tabs.add_tab()
	_tabs.add_tab()
	_tabs.tab_changed.connect(func(index: int) -> void: page_changed.emit(index as Page))
	add_child(TwoSheetFolder.tab_strip(_tabs))


func _add_header() -> void:
	var header := HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 16)
	_summary.size_flags_horizontal = SIZE_EXPAND_FILL
	for label: Label in [_title, _summary]:
		label.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		label.size_flags_vertical = SIZE_SHRINK_CENTER
		header.add_child(label)
	add_child(header)
