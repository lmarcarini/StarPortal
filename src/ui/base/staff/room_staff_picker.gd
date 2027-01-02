class_name RoomStaffPicker
extends Control
## The room card's person picker (owner playtest 2026-12-26), the mission sheet's [PersonPicker]
## for a room: a paper card beside the room card, opened by pressing an empty place. One
## [PickerRow] per person on base of the room's role: free people first, then those working in
## another room (picking one moves them), then those on a team (dimmed, not pickable). Pressing a
## row emits [signal person_chosen]; CLOSE or Esc closes it. Reads state only.
## Bible: docs/content/interface-reference.md section 8 (room_panel)

## A person was chosen for the open room.
signal person_chosen(person_id: StringName)

const WIDTH: float = 300.0
## Most height of the card; more people scroll.
const MOST_HEIGHT: float = 540.0
## Gap between the room card and this one.
const GAP: float = 8.0
const _ROW_HEIGHT: float = 52.0
const _ROW_GAP: float = 4.0
const _TOP: float = 70.0
const _BOTTOM: float = 60.0
const _NOTE_HEIGHT: float = 56.0

var close_key: RefKey = RefKey.new()

var _state: GameState = null
var _room: RoomState = null
## What the rows were last built from; they are rebuilt only when it changes.
var _signature: int = 0
var _rows: VBoxContainer = VBoxContainer.new()
var _scroll: ScrollContainer = ScrollContainer.new()
var _note: Label = Label.new()


func _init() -> void:
	name = &"RoomStaffPicker"
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_scroll.position = Vector2(12, _TOP)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_rows.custom_minimum_size.x = WIDTH - 36.0
	_rows.add_theme_constant_override(&"separation", int(_ROW_GAP))
	_scroll.add_child(_rows)
	add_child(_scroll)
	_note.position = Vector2(14, _TOP)
	_note.size = Vector2(WIDTH - 28.0, _NOTE_HEIGHT)
	_note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_color_override(&"font_color", RefPaint.INK)
	_note.add_theme_font_override(
		&"font", RefText.make(RefText.LABEL_MEDIUM, 0, RefPaint.INK, 1.0).get_font()
	)
	_note.add_theme_font_size_override(&"font_size", 17)
	add_child(_note)
	close_key.name = "Close"
	close_key.label = &"PICKER_CLOSE"
	close_key.label_size = 15
	close_key.size = Vector2(130, 36)
	close_key.pressed.connect(close)
	add_child(close_key)


## Opens the picker for the empty place of [param room]. The first row takes the focus, shown
## only when [param by_keys] (keyboard or gamepad opened it).
func open_for(state: GameState, room: RoomState, by_keys: bool) -> void:
	_state = state
	_room = room
	show()
	_rebuild()
	var first: Control = _first_row()
	(first if first != null else close_key).grab_focus(not by_keys)


## Closes the picker.
func close() -> void:
	_state = null
	_room = null
	hide()


## True while the picker is open.
func is_open() -> bool:
	return _room != null


## Rereads the people, and closes once the room has no place left to fill.
func refresh() -> void:
	if not is_open():
		return
	if StaffRules.free_slots(_state, _room) <= 0 or not PowerRules.is_standing(_room):
		close()
		return
	if _signature_now() != _signature:
		_rebuild()


## The rows shown, in order.
func get_rows() -> Array[PickerRow]:
	var found: Array[PickerRow] = []
	for child: Node in _rows.get_children():
		found.append(child as PickerRow)
	return found


## The line shown when nobody on base has the room's role; "" otherwise.
func get_note() -> String:
	return _note.text


## Where a picker of [param picker] pixels stands beside [param card] in a view of [param view]
## pixels (all in the view's coordinates): on the side away from the room ([param on_left]), or
## on the other when there is no space, inside the area the room card keeps to.
static func stand(card: Rect2, picker: Vector2, view: Vector2, on_left: bool) -> Vector2:
	var area: Rect2 = BaseLayout.CARD_AREA
	var left: float = card.position.x - GAP - picker.x
	var right: float = card.end.x + GAP
	var fits_left: bool = left >= area.position.x
	var fits_right: bool = right + picker.x <= view.x - area.size.x
	var go_left: bool = fits_left if on_left else not fits_right
	var bottom: float = maxf(area.position.y, view.y - area.size.y - picker.y)
	return Vector2(left if go_left else right, clampf(card.position.y, area.position.y, bottom))


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _signature_now() -> int:
	var parts: Array = [_room.id]
	for person: PersonState in StaffPicks.candidates_for(_state, _room):
		parts.append_array([person.id, person.room_id, person.injury])
		parts.append(StaffRules.is_on_team(_state, person.id))
	return hash(parts)


func _rebuild() -> void:
	_signature = _signature_now()
	var focused: StringName = _focused_person()
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	for person: PersonState in StaffPicks.candidates_for(_state, _room):
		var row: PickerRow = _row_for(person)
		_rows.add_child(row)
		if person.id == focused and not row.disabled:
			row.grab_focus(true)
	if not focused.is_empty() and _focused_person().is_empty():
		close_key.grab_focus(true)
	_fit()
	queue_redraw()


## Sizes the card to its rows, or to the note when there are none.
func _fit() -> void:
	var count: int = _rows.get_child_count()
	_note.visible = count == 0
	_note.text = "" if count > 0 else tr(&"PICKER_NOBODY").format({"role": _role().to_lower()})
	var rows: float = count * (_ROW_HEIGHT + _ROW_GAP) if count > 0 else _NOTE_HEIGHT
	var list: float = minf(rows, MOST_HEIGHT - _TOP - _BOTTOM)
	_scroll.size = Vector2(WIDTH - 24.0, list)
	size = Vector2(WIDTH, _TOP + list + _BOTTOM)
	close_key.position = Vector2(WIDTH - 142.0, size.y - 48.0)


func _row_for(person: PersonState) -> PickerRow:
	var row := PickerRow.new()
	row.name = "Pick_" + String(person.id)
	row.custom_minimum_size = Vector2(WIDTH - 36.0, _ROW_HEIGHT)
	row.show_for_room(_state, person, _room)
	if not row.disabled:
		row.pressed.connect(person_chosen.emit.bind(person.id))
	return row


func _first_row() -> Control:
	for row: PickerRow in get_rows():
		if not row.disabled:
			return row
	return null


func _focused_person() -> StringName:
	for row: PickerRow in get_rows():
		if row.has_focus():
			return row.get_person().id
	return &""


func _role() -> String:
	return PersonnelText.role_name(StaffRules.slot_role(_state, _room))


func _draw() -> void:
	if not is_open():
		return
	RefPaint.paper(self, Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0))
	var title: RefText = RefText.make(RefText.LABEL, 20, RefPaint.INK, 2.0)
	title.draw(self, Vector2(14, 12), tr(&"PICKER_TITLE"))
	var role: RefText = RefText.make(RefText.LABEL_MEDIUM, 15, DeskPaint.INK_DIM, 1.0)
	role.draw(self, Vector2(14, 40), _role().to_upper())
