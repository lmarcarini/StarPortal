class_name LocationsDrawer
extends Control
## The Office's Locations drawer pulled out over the desk (M18-07,
## docs/content/m18-simple-record.md section 7): a card index of every known location except
## home, one paper row each (LocationRow). Manila divider tabs filter it (All, Not surveyed,
## Report due, Team there, Pinned, each with its count); BIOME chips narrow it (any combination;
## none means all); the drawer front holds the SORT switch (Name, Address, Threat, Last visit;
## default Last visit) and the count. The rows scroll (wheel, drag, gamepad). A row opens its
## record ([signal record_requested]); its pin asks to pin or unpin ([signal pin_requested]); Esc
## pushes the drawer back ([signal closed]). It re-reads the state when a world's status, fact,
## name or report changes (also while paused). Reads state only.
## Bible: docs/content/m18-simple-record.md section 7

## Asks to open the record of [param world_id].
signal record_requested(world_id: StringName)
## Asks to pin ([param on]) or unpin the Address Book entry of [param world_id].
signal pin_requested(world_id: StringName, on: bool)
## Esc pushed the drawer back.
signal closed

const _TAB: Vector2 = Vector2(168, 50)
const _CHIP: Vector2 = Vector2(78, 28)

var _state: GameState = null
var _filter: LocationIndexRules.Filter = LocationIndexRules.Filter.ALL
var _sort: LocationIndexRules.Sort = LocationIndexRules.Sort.LAST_VISIT
var _biomes: Array[int] = []
var _tabs: Array[IndexTab] = []
var _chips: Array[IndexTab] = []
var _sorts: Array[IndexTab] = []
var _count: Label = RecordFolderLook.label(RefText.LABEL, 16, DeskPaint.SHEET, 2)
var _scroll: ScrollContainer = ScrollContainer.new()
var _list: VBoxContainer = VBoxContainer.new()
var _rows: Array[LocationRow] = []
var _refresh_queued: bool = false


func _init() -> void:
	name = &"LocationsDrawer"
	for filter: int in LocationIndexRules.FILTER_KEYS.size():
		var tab: IndexTab = _tab("Tab_%d" % filter, IndexTab.Look.DIVIDER, _TAB)
		tab.caption = LocationIndexRules.FILTER_KEYS[filter]
		tab.pressed.connect(set_filter.bind(filter))
		_tabs.append(tab)
	for biome: int in RecordFolderText.BIOME_KEYS.size():
		var chip: IndexTab = _tab("Biome_%d" % biome, IndexTab.Look.CHIP, _CHIP)
		chip.caption = RecordFolderText.BIOME_KEYS[biome]
		chip.pressed.connect(toggle_biome.bind(biome))
		_chips.append(chip)
	for sort: int in LocationIndexRules.SORT_KEYS.size():
		var word: IndexTab = _tab("Sort_%d" % sort, IndexTab.Look.SORT, Vector2(96, 30))
		word.caption = LocationIndexRules.SORT_KEYS[sort]
		word.pressed.connect(set_sort.bind(sort))
		_sorts.append(word)
	_count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_count)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 4)
	_scroll.add_child(_list)
	add_child(_scroll)
	resized.connect(_layout)
	hide()


func _enter_tree() -> void:
	for event: Signal in LocationDesk.events():
		event.connect(_queue_refresh)


func _exit_tree() -> void:
	for event: Signal in LocationDesk.events():
		event.disconnect(_queue_refresh)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		closed.emit()
		get_viewport().set_input_as_handled()


## Pulls the drawer out showing [param state].
func open(state: GameState) -> void:
	_state = state
	show()
	refresh()
	var first: Control = _rows[0] if not _rows.is_empty() else _tabs[0]
	first.grab_focus.call_deferred()


## Re-reads the state.
func refresh() -> void:
	if _state == null or not visible:
		return
	for filter: int in _tabs.size():
		_tabs[filter].count = LocationIndexRules.count(_state, filter as LocationIndexRules.Filter)
		_tabs[filter].active = filter == _filter
	for biome: int in _chips.size():
		_chips[biome].active = _biomes.has(biome)
	for sort: int in _sorts.size():
		_sorts[sort].active = sort == _sort
	var shown: Array[StringName] = LocationIndexRules.shown(_state, _filter, _biomes, _sort)
	_count.text = tr(&"LOCATIONS_COUNT").format({"count": shown.size()})
	_show_rows(shown)


## Shows only the locations passing [param filter] (a LocationIndexRules.Filter).
func set_filter(filter: int) -> void:
	_filter = filter as LocationIndexRules.Filter
	refresh()


## Turns the chip of [param biome] (WorldDef.Biome) on or off.
func toggle_biome(biome: int) -> void:
	if _biomes.has(biome):
		_biomes.erase(biome)
	else:
		_biomes.append(biome)
	refresh()


## Sorts by [param sort] (a LocationIndexRules.Sort).
func set_sort(sort: int) -> void:
	_sort = sort as LocationIndexRules.Sort
	refresh()


## The rows shown, in order.
func get_rows() -> Array[LocationRow]:
	return _rows


## The divider tabs, in LocationIndexRules.Filter order.
func get_tabs() -> Array[IndexTab]:
	return _tabs


## The biome chips, in WorldDef.Biome order.
func get_chips() -> Array[IndexTab]:
	return _chips


func _queue_refresh(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	if not _refresh_queued:
		_refresh_queued = true
		_refresh_later.call_deferred()


func _refresh_later() -> void:
	_refresh_queued = false
	refresh()


func _show_rows(shown: Array[StringName]) -> void:
	for row: LocationRow in _rows:
		_list.remove_child(row)
		row.queue_free()
	_rows.clear()
	for world_id: StringName in shown:
		var row := LocationRow.new()
		row.show_world(_state, world_id)
		row.pressed.connect(record_requested.emit.bind(world_id))
		row.pin_toggled.connect(pin_requested.emit)
		_list.add_child(row)
		_rows.append(row)


func _tab(node_name: String, look: IndexTab.Look, tab_size: Vector2) -> IndexTab:
	var tab := IndexTab.new()
	tab.name = node_name
	tab.look = look
	tab.custom_minimum_size = tab_size
	tab.size = tab_size
	add_child(tab)
	return tab


func _layout() -> void:
	var x: float = DeskLayout.TABS_X
	for tab: IndexTab in _tabs:
		tab.position = Vector2(x, 0)
		x += tab.size.x + 8.0
	x = 100.0
	for chip: IndexTab in _chips:
		chip.position = Vector2(x, 76)
		x += chip.size.x + 6.0
	_scroll.position = Vector2(24, 120)
	_scroll.size = Vector2(size.x - 48.0, size.y - 120.0 - 60.0)
	x = 90.0
	for word: IndexTab in _sorts:
		word.position = Vector2(x, size.y - 46)
		x += word.size.x + 2.0
	_count.position = Vector2(size.x - 260, size.y - 44)
	_count.size = Vector2(236, 28)


func _draw() -> void:
	var body := Rect2(Vector2(0, 40), size - Vector2(0, 40))
	draw_rect(body.grow(3.0), Color8(12, 13, 11))
	DeskPaint.tiled(self, body, DeskPaint.WOOD, Color8(120, 84, 52))
	draw_rect(Rect2(24, 114, size.x - 48, size.y - 114 - 64), Color8(28, 22, 16))
	var front := Rect2(Vector2(0, size.y - 56), Vector2(size.x, 56))
	draw_rect(front, Color8(64, 44, 28))
	var bar := Rect2(24, size.y - 48, 490, 34)
	draw_rect(bar, DeskPaint.MANILA)
	RefText.make(RefText.LABEL, 15, DeskPaint.INK, 3.0).draw(
		self, Vector2(36, bar.get_center().y), tr(&"LOCATIONS_SORT"), "lm"
	)
	RefText.make(RefText.LABEL, 15, DeskPaint.SHEET.darkened(0.1), 3.0).draw(
		self, Vector2(30, 90), tr(&"LOCATIONS_BIOME"), "lm"
	)
