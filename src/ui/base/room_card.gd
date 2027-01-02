class_name RoomCard
extends Control
## The selected room's card, a sheet of paper that stands beside its room (interface-reference.md
## sections 4 and 8): the room's name, what it is doing with a progress bar, the people in it (a
## [RoomFaceKey] each: a press takes the person out of the room) and its empty places (a
## [RoomSlotKey] each: a press opens the [RoomStaffPicker] beside the card), and the POWER switch
## with its MW. The key in the corner opens the drawer under it, with the
## [RoomPanel]: what is installed, the doors, and DEMOLISH. No room, no card. Reads the state only.
## Bible: docs/content/interface-reference.md sections 4 and 8

## Emitted when the POWER key is pressed for [param room_id].
signal power_pressed(room_id: StringName)
## Emitted when a face is pressed: unassign [param person_id].
signal unassign_pressed(person_id: StringName)
## Emitted when [param person_id] is picked for an empty place: assign them to [param room_id].
signal assign_pressed(person_id: StringName, room_id: StringName)

const WIDTH: float = 336.0
const PAD: float = 20.0
const FACE: float = 54.0
const FACE_PITCH: float = 61.0
## Faces that fit across the card. A room over its slots (after an update) shows this many.
const MOST_FACES: int = 4
## Most height of the drawer, in pixels.
const MOST_DRAWER: float = 380.0
## Height of a person's share under their face, and of each line on what the staff give.
const SHARE_HEIGHT: float = 20.0
const NOTE_HEIGHT: float = 21.0
const INK: Color = Color8(43, 29, 14)
const INK_SOFT: Color = Color8(100, 76, 44)
const BAR: Color = Color8(150, 66, 20)
const BAR_EMPTY: Color = Color8(190, 172, 130)

var power_key: RefKey = RefKey.new()
## Opens and closes the drawer.
var drawer_key: RefKey = RefKey.new()
## The people who can fill an empty place.
var picker: RoomStaffPicker = RoomStaffPicker.new()
## True when the card stands to the left of its room (RoomLeader): the picker opens on that side.
var stands_left: bool = false

var _room: RoomState = null
var _def: RoomDef = null
var _faces: Array[RoomFaceKey] = []
var _slots: Array[RoomSlotKey] = []
var _is_open: bool = false
## Where the staff row starts and the paper ends, in pixels.
var _staff_y: float = 0.0
var _paper_end: float = 0.0
## Height of the [RoomPanel]'s rows, in pixels, read only once their text has wrapped.
var _panel_tall: float = 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	power_key.name = "PowerKey"
	power_key.skin = RefKey.Finish.SWITCH
	power_key.label_size = 17
	power_key.pressed.connect(
		func() -> void: power_pressed.emit(_room.id if _room != null else &"")
	)
	add_child(power_key)
	drawer_key.name = "DrawerKey"
	drawer_key.skin = RefKey.Finish.DISC
	drawer_key.icon_id = &"gear"
	drawer_key.size = Vector2(36, 36)
	drawer_key.pressed.connect(toggle_drawer)
	add_child(drawer_key)
	picker.person_chosen.connect(_on_person_chosen)
	add_child(picker)


func _ready() -> void:
	drawer_key.set_help("BASE_CARD_DRAWER")
	var panel: Control = _panel()
	if panel != null:
		panel.minimum_size_changed.connect(_on_panel_resized)
	_layout()


## Shows [param room] built from [param def] (null: nothing selected, no card).
func show_room(room: RoomState, def: RoomDef) -> void:
	if room != _room:
		picker.close()
	_room = room
	_def = def
	visible = room != null and def != null
	_sync_faces()
	_layout()
	queue_redraw()


func _process(_delta: float) -> void:
	if _room != null:
		_sync_faces()
		_layout()
		queue_redraw()


## The faces shown, first slot first.
func get_faces() -> Array[RoomFaceKey]:
	return _faces.filter(func(face: RoomFaceKey) -> bool: return face.visible)


## The empty places shown, in order.
func get_slots() -> Array[RoomSlotKey]:
	return _slots.filter(func(slot: RoomSlotKey) -> bool: return slot.visible)


## Opens or closes the drawer.
func toggle_drawer() -> void:
	_is_open = not _is_open
	_layout()
	queue_redraw()


## Whether the drawer is open.
func is_drawer_open() -> bool:
	return _is_open


func _layout() -> void:
	var state: GameState = _state()
	if state == null or _room == null or _def == null:
		return
	var work: Array = RoomCardText.work(state, _room, _def)
	var line: String = work[0]
	var share: float = work[1]
	_staff_y = 62.0 + (24.0 if not line.is_empty() else 0.0) + (18.0 if share >= 0.0 else 0.0)
	_layout_power(state)
	var row: bool = _def.staff_slots > 0 or power_key.visible
	_paper_end = _staff_y + (24.0 + FACE + 20.0 if row else 8.0)
	var notes: int = ControlRoomText.lines(state, _room).size()
	if notes > 0:
		_paper_end += SHARE_HEIGHT + notes * NOTE_HEIGHT
	drawer_key.position = Vector2(WIDTH - 36.0 - 14.0, 14)
	for k: int in _faces.size():
		_faces[k].position = _slot_rect(k).position
	for k: int in _slots.size():
		_slots[k].position = _slot_rect(k).position
	size = Vector2(WIDTH, _paper_end + _layout_drawer())
	if picker.is_open():
		var card := Rect2(position, size)
		var view: Vector2 = get_parent_area_size()
		picker.position = RoomStaffPicker.stand(card, picker.size, view, stands_left) - position


func _layout_power(state: GameState) -> void:
	var power: String = RoomCardText.power(state, _room, _def)
	power_key.visible = not power.is_empty()
	power_key.label = power
	var on: bool = PowerRules.is_switched_on(state, _room, _def)
	power_key.style = RefPaint.KeyStyle.LIT if on else RefPaint.KeyStyle.STEEL
	power_key.disabled = PowerRules.switch_mw(state, _def) <= 0.0
	power_key.size = Vector2(68, FACE)
	power_key.position = Vector2(WIDTH - 72.0, _staff_y + 24.0)


func _panel() -> Control:
	return get_node_or_null(^"RoomPanel") as Control


## Fits the drawer to the panel's rows. The panel rebuilds its rows as the clock runs, and new
## rows measure too tall until the containers give them their width; this signal comes after that,
## before the frame is drawn. Measuring in _process made the card flicker.
func _on_panel_resized() -> void:
	_panel_tall = _panel().get_combined_minimum_size().y
	_layout()
	queue_redraw()


## Lays the [RoomPanel] in the drawer; returns the drawer's height (0 while closed).
func _layout_drawer() -> float:
	var panel: Control = _panel()
	if panel == null:
		return 0.0
	panel.visible = _is_open
	if not _is_open:
		return 0.0
	var tall: float = clampf(_panel_tall + 28.0, 80.0, MOST_DRAWER)
	panel.position = Vector2(16, _paper_end + 14.0)
	panel.size = Vector2(WIDTH - 32.0, tall - 28.0)
	return tall


func _state() -> GameState:
	return SimClock.simulation.state if SimClock.simulation != null else null


func _draw() -> void:
	var state: GameState = _state()
	if _room == null or _def == null or state == null:
		return
	if _is_open:
		_draw_drawer()
	_draw_paper()
	var title: RefText = RefText.make(RefText.LABEL, 31, INK)
	var name_text: String = RefFit.clipped(title, tr(_def.name_key), WIDTH - PAD * 2.0 - 40.0)
	title.draw(self, Vector2(PAD, 34), name_text, "lm")
	_draw_work(state)
	var small: RefText = RefText.make(RefText.LABEL_MEDIUM, 18, INK_SOFT)
	var staff: String = RoomCardText.staff(state, _room, _def).capitalize()
	small.draw(self, Vector2(PAD, _staff_y + 8.0), staff, "lm")
	_draw_notes(state)


## What each person gives, under their face, then what the staff give together: only for the
## Control Room (ControlRoomText).
func _draw_notes(state: GameState) -> void:
	var lines: Array[String] = ControlRoomText.lines(state, _room)
	if lines.is_empty():
		return
	var top: float = _staff_y + 24.0 + FACE
	var share: RefText = RefText.make(RefText.LABEL, 17, INK)
	for face: RoomFaceKey in get_faces():
		var given: String = ControlRoomText.share(state, _room, face.get_person())
		share.draw(self, Vector2(face.position.x + FACE * 0.5, top + 12.0), given, "mm")
	var first: RefText = RefText.make(RefText.LABEL, 19, INK if _is_run(state) else BAR)
	var rest: RefText = RefText.make(RefText.LABEL_MEDIUM, 17, INK_SOFT)
	for k: int in lines.size():
		var style: RefText = RefFit.shrunk(
			first if k == 0 else rest, lines[k], WIDTH - PAD * 2.0, 13
		)
		var at := Vector2(PAD, top + SHARE_HEIGHT + 16.0 + k * NOTE_HEIGHT)
		style.draw(self, at, lines[k], "lm")


func _is_run(state: GameState) -> bool:
	return ControlRoomRules.can_dial(state)


## The sheet, with its cut corner and its soft shadow.
func _draw_paper() -> void:
	var cut: float = 18.0
	var sheet: PackedVector2Array = [
		Vector2.ZERO,
		Vector2(WIDTH, 0),
		Vector2(WIDTH, _paper_end - cut),
		Vector2(WIDTH - cut, _paper_end),
		Vector2(0, _paper_end)
	]
	for i: int in 4:
		draw_set_transform(Vector2(0, 3.0 + i * 2.0))
		draw_colored_polygon(sheet, Color(0, 0, 0, 0.14))
	draw_set_transform(Vector2.ZERO)
	var top: Color = Color8(238, 226, 192)
	var low: Color = Color8(218, 202, 160)
	draw_polygon(sheet, [top, top, low, low, low])
	RefPaint.grain(self, Rect2(0, 0, WIDTH, _paper_end - cut), 2.0)
	var fold: PackedVector2Array = [
		Vector2(WIDTH, _paper_end - cut),
		Vector2(WIDTH - cut, _paper_end),
		Vector2(WIDTH - cut, _paper_end - cut)
	]
	draw_colored_polygon(fold, Color8(190, 172, 128))


func _draw_drawer() -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(RingPaint.FACE_LOW, 0.96)
	box.border_color = RingPaint.BRONZE
	box.set_border_width_all(2)
	box.border_width_top = 0
	box.corner_radius_bottom_left = 8
	box.corner_radius_bottom_right = 8
	box.shadow_color = Color(0, 0, 0, 0.5)
	box.shadow_size = 8
	draw_style_box(box, Rect2(6, _paper_end - 4.0, WIDTH - 12.0, size.y - _paper_end + 4.0))


func _draw_work(state: GameState) -> void:
	var work: Array = RoomCardText.work(state, _room, _def)
	var line: String = work[0]
	var fraction: float = work[1]
	var style: RefText = RefText.make(RefText.LABEL_MEDIUM, 21, INK_SOFT)
	var room: float = WIDTH - PAD * 2.0
	var pct: String = "" if fraction < 0.0 else "%d%%" % floori(fraction * 100.0)
	style.draw(self, Vector2(WIDTH - PAD, 66), pct, "rm")
	line = RefFit.clipped(style, line.capitalize(), room - style.width(pct) - 10.0)
	style.draw(self, Vector2(PAD, 66), line, "lm")
	if fraction < 0.0:
		return
	var bar: Rect2 = Rect2(PAD, _staff_y - 16.0, room, 7)
	draw_rect(bar, BAR_EMPTY)
	bar.size.x *= clampf(fraction, 0.0, 1.0)
	draw_rect(bar, BAR)


## Puts a face key on each filled slot.
func _sync_faces() -> void:
	var state: GameState = _state()
	var people: Array[PersonState] = []
	if state != null and _room != null and _def != null:
		people = RoomCardText.people(state, _room).slice(0, maxi(_def.staff_slots, MOST_FACES))
	while _faces.size() < people.size():
		var face := RoomFaceKey.new()
		face.position = _slot_rect(_faces.size()).position
		face.size = Vector2(FACE, FACE)
		face.remove_pressed.connect(unassign_pressed.emit)
		add_child(face)
		_faces.append(face)
	for k: int in _faces.size():
		_faces[k].visible = k < people.size()
		if k < people.size():
			_faces[k].show_person(state, people[k], StaffRules.is_present(state, people[k], _room))
	picker.refresh()
	_sync_slots(people.size())


## Puts a key on each empty place after the first [param filled]. A place keeps its key, so the
## focus stays on it.
func _sync_slots(filled: int) -> void:
	var places: int = 0 if _def == null else _def.staff_slots
	while _slots.size() < places:
		var slot := RoomSlotKey.new()
		slot.size = Vector2(FACE, FACE)
		slot.pressed.connect(_on_slot_pressed.bind(slot))
		add_child(slot)
		move_child(picker, -1)
		_slots.append(slot)
	for k: int in _slots.size():
		_slots[k].visible = k >= filled and k < places
		if _slots[k].visible:
			_slots[k].show_place(PowerRules.is_standing(_room), picker.is_open())


## Opens the picker, or closes it when it is open.
func _on_slot_pressed(slot: RoomSlotKey) -> void:
	if picker.is_open():
		picker.close()
		return
	picker.open_for(_state(), _room, slot.has_focus(true))
	_sync_faces()
	_layout()


func _on_person_chosen(person_id: StringName) -> void:
	picker.close()
	assign_pressed.emit(person_id, _room.id)


func _slot_rect(index: int) -> Rect2:
	return Rect2(PAD + index * FACE_PITCH, _staff_y + 24.0, FACE, FACE)
