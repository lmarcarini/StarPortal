class_name RoomCard
extends Control
## The selected room's card, a sheet of paper that stands beside its room (interface-reference.md
## sections 8 and 11): the room's name, what it is doing with a progress bar, the people in it (a
## [RoomFaceKey] each: a press takes the person out of the room) and its empty places, and the
## POWER switch with its MW. The key in the corner opens the drawer under it, with the
## [RoomPanel]: what is installed, the doors, and DEMOLISH. No room, no card. Reads the state only.
## Bible: docs/content/interface-reference.md sections 8 and 11

## Emitted when the POWER key is pressed for [param room_id].
signal power_pressed(room_id: StringName)
## Emitted when a face is pressed: unassign [param person_id].
signal unassign_pressed(person_id: StringName)

const WIDTH: float = 336.0
const PAD: float = 20.0
const FACE: float = 54.0
const FACE_PITCH: float = 61.0
## Faces that fit across the card. A room over its slots (after an update) shows this many.
const MOST_FACES: int = 4
## Most height of the drawer, in pixels.
const MOST_DRAWER: float = 380.0
const INK: Color = Color8(43, 29, 14)
const INK_SOFT: Color = Color8(100, 76, 44)
const BAR: Color = Color8(150, 66, 20)
const BAR_EMPTY: Color = Color8(190, 172, 130)

var power_key: RefKey = RefKey.new()
## Opens and closes the drawer.
var drawer_key: RefKey = RefKey.new()

var _room: RoomState = null
var _def: RoomDef = null
var _faces: Array[RoomFaceKey] = []
var _is_open: bool = false
## Where the staff row starts and the paper ends, in pixels.
var _staff_y: float = 0.0
var _paper_end: float = 0.0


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


func _ready() -> void:
	drawer_key.set_help("BASE_CARD_DRAWER")
	_layout()


## Shows [param room] built from [param def] (null: nothing selected, no card).
func show_room(room: RoomState, def: RoomDef) -> void:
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
	drawer_key.position = Vector2(WIDTH - 36.0 - 14.0, 14)
	for k: int in _faces.size():
		_faces[k].position = _slot_rect(k).position
	size = Vector2(WIDTH, _paper_end + _layout_drawer())


func _layout_power(state: GameState) -> void:
	var power: String = RoomCardText.power(state, _room, _def)
	power_key.visible = not power.is_empty()
	power_key.label = power
	var on: bool = PowerRules.is_switched_on(state, _room, _def)
	power_key.style = RefPaint.KeyStyle.LIT if on else RefPaint.KeyStyle.STEEL
	power_key.disabled = PowerRules.switch_mw(state, _def) <= 0.0
	power_key.size = Vector2(68, FACE)
	power_key.position = Vector2(WIDTH - 72.0, _staff_y + 24.0)


## Lays the [RoomPanel] in the drawer; returns the drawer's height (0 while closed).
func _layout_drawer() -> float:
	var panel: Control = get_node_or_null(^"RoomPanel") as Control
	if panel == null:
		return 0.0
	panel.visible = _is_open
	if not _is_open:
		return 0.0
	var tall: float = clampf(panel.get_combined_minimum_size().y + 28.0, 80.0, MOST_DRAWER)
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
	_draw_empty_slots(RoomCardText.people(state, _room).size())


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


func _slot_rect(index: int) -> Rect2:
	return Rect2(PAD + index * FACE_PITCH, _staff_y + 24.0, FACE, FACE)


func _draw_empty_slots(filled: int) -> void:
	for k: int in range(filled, _def.staff_slots):
		var at: Rect2 = _slot_rect(k)
		var corners: PackedVector2Array = [
			at.position,
			Vector2(at.end.x, at.position.y),
			at.end,
			Vector2(at.position.x, at.end.y),
			at.position
		]
		for side: int in 4:
			draw_dashed_line(corners[side], corners[side + 1], INK_SOFT, 2.0, 6.0)
		var plus := Rect2(at.get_center() - Vector2(10, 10), Vector2(20, 20))
		RefIcons.draw(self, &"plus", plus, INK_SOFT)
