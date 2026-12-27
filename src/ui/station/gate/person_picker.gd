class_name PersonPicker
extends Control
## The mission sheet's person picker (M18-06, docs/content/m18-simple-record.md section 6): a
## paper card beside the sheet, opened by pressing a place. Profession filter keys (All, Sol, Eng,
## Sci, Med, Ana) over one row per person who could go: face, name, profession, skill dots, and
## FREE, ON TEAM, or the room they work in (they can go: the sheet warns before GO). Pressing a
## row emits [signal person_chosen]; TAKE OFF empties a filled place; CLOSE or Esc closes it.
## Reads state only.
## Bible: docs/content/m18-simple-record.md section 6

## A person was chosen for the open place.
signal person_chosen(slot: int, person_id: StringName)
## The open place's holder is to leave the team.
signal take_off_requested(slot: int)

## Size of the card.
const SIZE: Vector2 = Vector2(300, 540)
## The profession filters, in key order (&"" for all).
const FILTERS: Array[StringName] = [
	&"",
	StartingStaff.SOLDIER,
	StartingStaff.ENGINEER,
	StartingStaff.SCIENTIST,
	StartingStaff.MEDIC,
	StartingStaff.ANALYST,
]
const FILTER_KEYS: Array[StringName] = [
	&"PICKER_ALL", &"PICKER_SOL", &"PICKER_ENG", &"PICKER_SCI", &"PICKER_MED", &"PICKER_ANA"
]
## Gap between the sheet and the card, in the sheet's pixels.
const GAP: float = 8.0
const _ROW_HEIGHT: float = 52.0

var _slot: int = -1
var _filter: StringName = &""
var _state: GameState = null
var _draft: ExpeditionPlanDraft = null
var _filter_keys: Array[RefKey] = []
var _rows: VBoxContainer = VBoxContainer.new()
var _take_off: RefKey = RefKey.new()
var _close: RefKey = RefKey.new()


func _ready() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	draw.connect(func() -> void: RefPaint.paper(self, Rect2(Vector2.ZERO, SIZE), Color(0, 0, 0, 0)))
	for index: int in FILTERS.size():
		var key := RefKey.new()
		key.name = "Filter_%d" % index
		key.label = FILTER_KEYS[index]
		key.label_size = 14
		key.toggle_mode = true
		key.position = Vector2(12 + index * 46, 40)
		key.size = Vector2(42, 28)
		key.pressed.connect(set_filter.bind(FILTERS[index]))
		add_child(key)
		_filter_keys.append(key)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(12, 78)
	scroll.size = Vector2(SIZE.x - 24, SIZE.y - 78 - 56)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_rows.custom_minimum_size.x = SIZE.x - 36
	_rows.add_theme_constant_override(&"separation", 4)
	scroll.add_child(_rows)
	add_child(scroll)
	_build_keys()
	hide()


func _build_keys() -> void:
	for entry: Array in [
		[_take_off, "TakeOff", &"PICKER_TAKE_OFF"], [_close, "Close", &"PICKER_CLOSE"]
	]:
		var key: RefKey = entry[0]
		key.name = entry[1]
		key.label = entry[2]
		key.label_size = 15
		key.size = Vector2(130, 36)
		add_child(key)
	_take_off.position = Vector2(12, SIZE.y - 48)
	_close.position = Vector2(SIZE.x - 142, SIZE.y - 48)
	_take_off.pressed.connect(func() -> void: take_off_requested.emit(_slot))
	_close.pressed.connect(close)


## Opens the picker for place [param slot] of [param draft] in [param state].
func open_for(state: GameState, draft: ExpeditionPlanDraft, slot: int) -> void:
	_state = state
	_draft = draft
	_slot = slot
	show()
	refresh()
	var first: Control = _first_row()
	(first if first != null else _close).grab_focus.call_deferred()


## Stands the card beside [param sheet] ([param width] wide): on its right, or on its left where
## the right would run off the screen (the portal view, whose sheet is against the right edge).
func stand_beside(sheet: Control, width: float) -> void:
	var right: float = sheet.position.x + (width + GAP + SIZE.x) * sheet.scale.x
	var fits: bool = right <= sheet.get_parent_area_size().x
	position = Vector2(width + GAP if fits else -SIZE.x - GAP, 0.0)


## Closes the picker.
func close() -> void:
	_slot = -1
	hide()


## The place the picker is open for; -1 while closed.
func get_slot() -> int:
	return _slot if visible else -1


## Shows only people of [param role] (&"" for everyone).
func set_filter(role: StringName) -> void:
	_filter = role
	refresh()


## Rebuilds the rows from the state.
func refresh() -> void:
	if _state == null:
		return
	for index: int in _filter_keys.size():
		_filter_keys[index].set_pressed_no_signal(FILTERS[index] == _filter)
		_filter_keys[index].style = (
			RefPaint.KeyStyle.LIT if FILTERS[index] == _filter else RefPaint.KeyStyle.STEEL
		)
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	for person: PersonState in candidates(_state, _filter):
		_rows.add_child(_row_for(person))
	_take_off.visible = _slot >= 0 and _slot < _draft.people.size()
	queue_redraw()


## The rows shown, in order.
func get_rows() -> Array[PickerRow]:
	var found: Array[PickerRow] = []
	for child: Node in _rows.get_children():
		found.append(child as PickerRow)
	return found


## The people who could be picked (free, or on the team) and then those who work in a room, of
## [param role] (&"" for all), in roster order.
static func candidates(state: GameState, role: StringName) -> Array[PersonState]:
	var found: Array[PersonState] = []
	for person: PersonState in ExpeditionRules.free_people(state):
		if role.is_empty() or person.role == role:
			found.append(person)
	for person: PersonState in ExpeditionRules.people_at_posts(state):
		if role.is_empty() or person.role == role:
			found.append(person)
	return found


func _row_for(person: PersonState) -> PickerRow:
	var row := PickerRow.new()
	row.name = "Pick_" + String(person.id)
	row.custom_minimum_size = Vector2(SIZE.x - 36, _ROW_HEIGHT)
	row.show_person(_state, person, person.id in _draft.people)
	if not row.disabled:
		row.pressed.connect(func() -> void: person_chosen.emit(_slot, person.id))
	return row


func _first_row() -> Control:
	for row: PickerRow in get_rows():
		if not row.disabled:
			return row
	return null


func _draw() -> void:
	var title: RefText = RefText.make(RefText.LABEL, 20, RefPaint.INK, 2.0)
	title.draw(self, Vector2(14, 12), tr(&"PICKER_TITLE"))
