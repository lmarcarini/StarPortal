class_name RoomDoorTool
extends Control
## The DOOR card of the BUILD tray (M16-03): while it is picked, the edge under the pointer
## between a room cell and a hall cell is highlighted (green to add a door, amber over a door)
## and a left click on a free edge submits AddRoomDoorCommand through [signal door_chosen].
## A click on a door selects it (owner playtest 2026-12-09): then a click on a free edge of the
## same room moves it there (MoveRoomDoorCommand), a click on it again or Delete removes it
## (RemoveRoomDoorCommand), and Esc lets it go. Esc with nothing selected, a right click,
## picking the card again, another level or hiding the tab put the tool away. Changes no state.
## Bible: docs/content/base-3d.md section 5

## Emitted with the command a click stands for.
signal door_chosen(command: Command)
## Emitted when the tool is put away by the player.
signal cancelled
## Emitted with the hint for the edge under the pointer ("" for none).
signal hint_changed(text: String)

## No edge: no cell and no side.
const NO_EDGE: Vector3i = Vector3i(-1, -1, -1)
## Pixels a right press may move and still count as a click.
const _CLICK_SLOP: float = 6.0

## The edge under the pointer as Vector3i(room cell x, y, side), or NO_EDGE.
var hover: Vector3i = NO_EDGE
## The room that owns the hovered edge, or &"".
var hover_room: StringName = &""
## True when the hovered edge has a door (a click removes it).
var hover_has_door: bool = false
## The selected door as Vector3i(room cell x, y, side), or NO_EDGE.
var selected: Vector3i = NO_EDGE
## The room of the selected door, or &"".
var selected_room: StringName = &""

var _plan: BasePlan = null
var _state: GameState = null
var _active: bool = false
var _level: int = 0
var _right_from: Vector2 = Vector2.INF


## Attaches the tool to [param plan] (as its child) to edit doors of [param state]'s rooms.
func attach(plan: BasePlan, state: GameState) -> void:
	_plan = plan
	_state = state
	if get_parent() == null:
		plan.add_child(self)
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_set_active(false)


## True while the tool is picked.
func is_active() -> bool:
	return _active


## Picks the tool on the plan's shown level.
func start() -> void:
	_level = _plan.level if _plan != null else 0
	_set_active(true)


## Puts the tool away; emits [signal cancelled] when [param by_player].
func stop(by_player: bool = false) -> void:
	_set_active(false)
	_clear_hover()
	if by_player:
		cancelled.emit()


## The edge nearest [param point] (this control's coordinates) that a door may stand on or
## stands on, as Vector3i(room cell x, y, side), or NO_EDGE; sets [member hover_room].
func edge_at(point: Vector2) -> Vector3i:
	var found: Array = RoomDoorEdges.at(_plan, _state, point)
	if found.is_empty():
		return NO_EDGE
	hover_room = found[1]
	return found[0]


## Moves the hover to the edge under [param point]
func point_to(point: Vector2) -> void:
	hover_room = &""
	hover = edge_at(point)
	hover_has_door = false
	if hover != NO_EDGE:
		var room: RoomState = _state.base.find_room(hover_room)
		hover_has_door = (
			room != null and room.find_door(Vector2i(hover.x, hover.y), hover.z) != null
		)
	hint_changed.emit(hint())


## The hint for the hovered edge.
func hint() -> String:
	var key: StringName = &"BASE_ROOM_DOOR_HINT_NONE"
	if hover == selected and hover != NO_EDGE:
		key = &"BASE_ROOM_DOOR_HINT_REMOVE"
	elif hover_has_door:
		key = &"BASE_ROOM_DOOR_HINT_SELECT"
	elif hover != NO_EDGE and selected != NO_EDGE and hover_room == selected_room:
		key = &"BASE_ROOM_DOOR_HINT_MOVE"
	elif hover != NO_EDGE:
		key = &"BASE_ROOM_DOOR_HINT_ADD"
	elif selected != NO_EDGE:
		key = &"BASE_ROOM_DOOR_HINT_SELECTED"
	return TranslationServer.translate(key)


## The command a click on the hovered edge stands for, or null when the click only selects (a
## door) or there is no edge.
func command() -> Command:
	if hover == NO_EDGE:
		return null
	var at := Vector2i(hover.x, hover.y)
	if hover == selected:
		return RemoveRoomDoorCommand.create(hover_room, at, hover.z)
	if hover_has_door:
		return null
	if selected != NO_EDGE and hover_room == selected_room:
		return MoveRoomDoorCommand.create(selected_room, selected, hover)
	return AddRoomDoorCommand.create(hover_room, at, hover.z)


## Submits the click on the hovered edge: selects a door, or adds, moves or removes one.
func confirm() -> void:
	var chosen: Command = command()
	if chosen == null:
		_select(hover if hover_has_door else NO_EDGE, hover_room if hover_has_door else &"")
		return
	_select(NO_EDGE, &"")
	door_chosen.emit(chosen)


## Removes the selected door (Delete); nothing without one.
func remove_selected() -> void:
	if selected == NO_EDGE:
		return
	var chosen := RemoveRoomDoorCommand.create(
		selected_room, Vector2i(selected.x, selected.y), selected.z
	)
	_select(NO_EDGE, &"")
	door_chosen.emit(chosen)


func _select(edge: Vector3i, room: StringName) -> void:
	selected = edge
	selected_room = room
	hint_changed.emit(hint())


func _process(_delta: float) -> void:
	if _plan != null and _plan.level != _level:
		stop(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree():
		if _active and not is_visible_in_tree():
			stop(true)


func _input(event: InputEvent) -> void:
	if not _active or not is_visible_in_tree() or not _plan.has_focus():
		return
	if event.is_action_pressed(&"ui_cancel", false, true):
		if selected != NO_EDGE:
			_select(NO_EDGE, &"")
		else:
			stop(true)
		get_viewport().set_input_as_handled()
	elif selected != NO_EDGE and event.is_action_pressed(&"ui_text_delete", false, true):
		remove_selected()
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseMotion and not _plan.is_dragging():
		point_to((event as InputEventMouseMotion).position)
		return
	var button := event as InputEventMouseButton
	if button == null:
		return
	if button.button_index == MOUSE_BUTTON_RIGHT:
		_right_click(button)
	elif button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		_plan.grab_focus()
		point_to(button.position)
		confirm()
		accept_event()


func _right_click(button: InputEventMouseButton) -> void:
	if button.pressed:
		_right_from = button.position
		return
	var moved: float = _right_from.distance_to(button.position)
	_right_from = Vector2.INF
	if moved <= _CLICK_SLOP:
		stop(true)


func _set_active(on: bool) -> void:
	_active = on
	mouse_filter = MOUSE_FILTER_PASS if on else MOUSE_FILTER_IGNORE
	set_process(on)


func _clear_hover() -> void:
	selected = NO_EDGE
	selected_room = &""
	hover = NO_EDGE
	hover_room = &""
	hover_has_door = false
	hint_changed.emit("")
