class_name RoomDoorTool
extends Control
## The DOOR card of the BUILD tray (M16-03): while it is picked, the edge under the pointer
## between a room cell and a hall cell is highlighted (green to add a door, amber to remove the
## one there) and a left click submits AddRoomDoorCommand or RemoveRoomDoorCommand through
## [signal door_chosen]. Esc, a right click, picking the card again, another level or hiding
## the tab put it away. Changes no state.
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


## Moves the hover to the edge under [param point] and redraws.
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
	queue_redraw()


## The hint for the hovered edge.
func hint() -> String:
	if hover == NO_EDGE:
		return TranslationServer.translate(&"BASE_ROOM_DOOR_HINT_NONE")
	var key: StringName = (
		&"BASE_ROOM_DOOR_HINT_REMOVE" if hover_has_door else &"BASE_ROOM_DOOR_HINT_ADD"
	)
	return TranslationServer.translate(key)


## The command a click on the hovered edge stands for, or null with no edge.
func command() -> Command:
	if hover == NO_EDGE:
		return null
	var at := Vector2i(hover.x, hover.y)
	if hover_has_door:
		return RemoveRoomDoorCommand.create(hover_room, at, hover.z)
	return AddRoomDoorCommand.create(hover_room, at, hover.z)


## Submits the click on the hovered edge.
func confirm() -> void:
	var chosen: Command = command()
	if chosen != null:
		door_chosen.emit(chosen)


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
		stop(true)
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


func _draw() -> void:
	if not _active or _plan == null or hover == NO_EDGE:
		return
	var cell: Rect2 = PlanTiles.rect_of(
		_plan, Rect2i(Vector2i(hover.x, hover.y), Vector2i.ONE), 0.0
	)
	var edge: Array[Vector2] = RoomDoorPainter.edge_points(cell, hover.z)
	var span: Vector2 = edge[1] - edge[0]
	var from: Vector2 = edge[0] + span * 0.2
	var to: Vector2 = edge[0] + span * 0.8
	var ink: Color = RefPaint.AMBER if hover_has_door else RefPaint.GREEN
	var across: Vector2 = Vector2(-span.y, span.x).normalized() * 6.0
	draw_line(from, to, Color(ink, 0.35), 14.0)
	draw_line(from, to, ink, 4.0)
	draw_line(from - across, from + across, ink, 4.0)
	draw_line(to - across, to + across, ink, 4.0)


func _set_active(on: bool) -> void:
	_active = on
	mouse_filter = MOUSE_FILTER_PASS if on else MOUSE_FILTER_IGNORE
	set_process(on)
	queue_redraw()


func _clear_hover() -> void:
	hover = NO_EDGE
	hover_room = &""
	hover_has_door = false
	hint_changed.emit("")
