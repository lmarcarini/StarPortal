class_name BasePlan
extends Control
## The plan of one base level, straight from above (docs/content/m2-base.md section 6): the
## interaction layer under the 3D picture (M16-19). It paints nothing itself: the 3D view
## (BaseView3D with PlanOverlay3D and PlanTags) draws the rooms, the selection, the cursor and
## the tags, and this control keeps the rules and the input they run on. The mouse wheel or
## the right stick zooms; a right or middle drag or the left stick pans; a click or (A) on
## the cursor cell selects what is there; the arrow keys or the D-pad move the cell cursor.
## Staff tokens stand on the plan (StaffLayer) and the unassigned are listed in a tray along
## its bottom
## (docs/content/interface-pass.md section 5).
## Bible: docs/content/m2-base.md section 6, game-design.md#base-building-and-power

## Emitted when the selection changes: a room id or [code]&""[/code].
signal selection_changed(selected: StringName)
## Emitted when a staff token is chosen on the plan or in the tray: a person id.
signal person_chosen(person_id: StringName)
## Emitted while a token is dragged, with the pointer's global position (level tabs).
signal drag_moved(global_point: Vector2)
## A placing hint or a refused drop's reason ("" clears it).
signal placement_message(text: String)
## A click or press on a built blast door: toggle it.
signal door_toggled(level: int, cell: Vector2i)

## Screen pixels per cell on the plan table at 1080p (interface-reference.md section 8).
const CELL_PX: float = 80.0

## Where the table's cell grid starts inside the glass (base_plan_grid minus base_glass); the
## default view snaps cell lines to it.
const GRID_ORIGIN: Vector2 = Vector2(16, 40)

## POWER mode: rooms tinted amber or grey with their MW (M6-04).
var power_view: bool = false
## The room lit from the POWER tray (its breaker is pointed at), or &"".
var lit_room: StringName = &""
## Level shown, 1 the top one.
var level: int = 1
## Cell under the keyboard and gamepad cursor.
var cursor: Vector2i = Vector2i.ZERO
## Zoom and pan of the plan inside this control.
var view: ZoomPan = ZoomPan.new()
## The staff tokens over the plan.
var staff_layer := StaffLayer.new()
## Squads, intruders and the objective (M4c-11).
var security_layer := SecurityLayer.new()
## While valid, Enter / (A) or a click on a cell gives it the cell (x, y, level) instead of
## selecting (a squad's Move to, M4c-12).
var order_target: Callable = Callable()
## Maps a point in this control to a position in cell units; the 3D view sets it (empty: 2D).
var cell_picker: Callable = Callable()
## The unassigned people, along the bottom of the plan.
var tray := UnassignedTray.new()
## The console's STAFF tray (M6-05): a person dropped on it while it shows is unassigned.
var staff_tray: Control = null

var _base: BaseState = null
var _defs: Dictionary = {}
var _selected: StringName = &""
var _dragging: bool = false
## SiteProgress by room id, for the sites' and demolitions' bars.
var _progress: Dictionary = {}


func _init() -> void:
	add_child(staff_layer)
	add_child(security_layer)
	add_child(tray)
	tray.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	tray.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tray.person_chosen.connect(_choose_person)


func _ready() -> void:
	focus_mode = FOCUS_ALL
	clip_contents = true
	resized.connect(_on_resized)


## Shows [param base], with its RoomDefs by id in [param defs]. Keeps the level when it still
## exists.
func show_base(base: BaseState, defs: Dictionary) -> void:
	_base = base
	_defs = defs
	level = clampi(level, 1, maxi(1, base.level_count))
	view.reset(Vector2(base.grid_size) * BasePlanPainter.CELL, size)
	frame_rooms()
	if base.find_room(_selected) == null:
		select(&"")
	var simulation: Simulation = SimClock.simulation
	if simulation != null and simulation.state.base == base:
		staff_layer.rebuild(simulation.state)


## Zooms to the table's 80 px cells and centres the shown level's rooms (corridors left out).
func frame_rooms() -> void:
	if _base != null:
		PlanFraming.frame(self, _base, _defs)


## Centres the plan on room [param id] at the table's zoom.
func centre_on(id: StringName) -> void:
	if _base != null:
		PlanFraming.centre_on(self, _base, _defs, id)


## Shows the bars of [param progress] (SiteProgress by room id, SiteProgress.for_rooms).
func show_progress(progress: Dictionary) -> void:
	_progress = progress


## Returns the progress shown for room [param id], or null.
func progress_of(id: StringName) -> SiteProgress:
	var found: Variant = _progress.get(id)
	return found if found is SiteProgress else null


## Shows level [param number] (clamped to the levels there are) and clears the selection.
func show_level(number: int) -> void:
	if _base == null:
		return
	var clamped: int = clampi(number, 1, maxi(1, _base.level_count))
	if clamped == level:
		return
	level = clamped
	select(&"")
	staff_layer.snap()


## Returns the selection: a room id or [code]&""[/code].
func selected() -> StringName:
	return _selected


## Selects [param id] (a room id or [code]&""[/code]).
func select(id: StringName) -> void:
	if id == _selected:
		return
	_selected = id
	selection_changed.emit(id)


## Returns what stands at [param cell] on the shown level: a room id or [code]&""[/code].
func item_at(cell: Vector2i) -> StringName:
	if _base == null:
		return &""
	for room: RoomState in BaseRules.rooms_on_level(_base, level):
		var def: RoomDef = _def(room.def_id)
		if def != null and BaseRules.footprint(room, def).has_point(cell):
			return room.id
	return &""


## The room under the mouse, or under the cell cursor while the plan has the keyboard or gamepad
## focus; &"" for none, or while something else is under the mouse.
func pointed_room() -> StringName:
	if get_viewport().gui_get_hovered_control() == self:
		return item_at(cell_at(get_local_mouse_position()))
	return item_at(cursor) if has_focus(true) else &""


## Returns the cell at [param point] in this control's coordinates.
func cell_at(point: Vector2) -> Vector2i:
	return Vector2i(spot_at(point).floor())


## Returns the position at [param point] in cell units (the cell is the floor of it): through
## [member cell_picker] when set (the 3D view), else by the plan's zoom and pan.
func spot_at(point: Vector2) -> Vector2:
	if cell_picker.is_valid():
		return cell_picker.call(point)
	return (point - view.offset) / view.scale() / BasePlanPainter.CELL


func _gui_input(event: InputEvent) -> void:
	if _placing_input(event) or _drag_input(event):
		accept_event()
		return
	if BasePlanInput.handle(self, event):
		accept_event()


## Starts placing [param person_id] (select-then-place): rooms that can take them light up;
## move the cursor and confirm, or click a room; Esc or (B) cancels.
func start_placing(person_id: StringName) -> void:
	var simulation: Simulation = SimClock.simulation
	if simulation == null or person_id == &"":
		return
	staff_layer.assign.start(simulation.state, person_id)
	var allowed: Array[StringName] = staff_layer.assign.allowed_rooms()
	if not allowed.is_empty():
		var room: RoomState = _base.find_room(allowed[0])
		if room != null:
			show_level(room.level)
			cursor = room.origin
	grab_focus()
	placement_message.emit(tr(&"STAFF_PLACE_HINT"))


## Places the person being placed in the room at [param point] (or on the tray), and says
## why when the command refuses. Returns true when it handled the drop.
func drop_at(point: Vector2) -> bool:
	return drop_in(item_at(cell_at(point)), point)


## As [method drop_at], on [param room_id] (&"" for none) unless [param point] is on the tray.
func drop_in(room_id: StringName, point: Vector2 = Vector2(-1.0, -1.0)) -> bool:
	var simulation: Simulation = SimClock.simulation
	if simulation == null or not staff_layer.assign.is_active():
		return false
	var done: bool = false
	if _is_on_tray(get_global_transform() * point):
		done = staff_layer.assign.unassign(simulation)
	else:
		done = room_id != &"" and staff_layer.assign.place(simulation, room_id)
	if not done:
		var reason: String = staff_layer.assign.last_reason
		placement_message.emit(reason if not reason.is_empty() else tr(&"STAFF_PLACE_NOWHERE"))
	else:
		placement_message.emit("")
	staff_layer.assign.cancel()
	return true


func _is_on_tray(global_point: Vector2) -> bool:
	for area: Control in [tray, staff_tray]:
		if area != null and area.is_visible_in_tree():
			if area.get_global_rect().has_point(global_point):
				return true
	return false


## A face tile dragged from the STAFF tray (M6-05) can drop on a room.
func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	var payload: Dictionary = data if data is Dictionary else {}
	return payload.has("person")


func _drop_data(at: Vector2, data: Variant) -> void:
	var payload: Dictionary = data if data is Dictionary else {}
	var person: StringName = payload.get("person", &"")
	start_placing(person)
	drop_at(at)


func _placing_input(event: InputEvent) -> bool:
	if not staff_layer.assign.is_active() or staff_layer.drag.is_dragging():
		return false
	if event.is_action_pressed(&"ui_cancel"):
		staff_layer.assign.cancel()
		placement_message.emit("")
		return true
	if event.is_action_pressed(&"ui_accept"):
		return drop_in(item_at(cursor))
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		return drop_at(click.position)
	return false


func _drag_input(event: InputEvent) -> bool:
	var motion := event as InputEventMouseMotion
	if motion != null:
		return PlanTokenInput.motion(self, motion)
	var drag: TokenDrag = staff_layer.drag
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return false
	if click.pressed:
		var person: StringName = staff_layer.token_at(click.position)
		if person == &"":
			return false
		drag.press(person, click.position)
		_choose_person(person)
		return true
	if drag.person_id == &"":
		return false
	var dragged: bool = drag.is_dragging()
	drag.release()
	if dragged:
		drop_at(click.position)
	return true


## Selects [param person_id]'s token and their room.
func _choose_person(person_id: StringName) -> void:
	staff_layer.focus_person(person_id)
	person_chosen.emit(person_id)


func _process(delta: float) -> void:
	BasePlanInput.apply_sticks(self, delta)


## Moves the cursor by [param step] cells, kept inside the grid.
func move_cursor(step: Vector2i) -> void:
	if _base == null:
		return
	cursor = (cursor + step).clamp(Vector2i.ZERO, _base.grid_size - Vector2i.ONE)


## Selects what stands at the cursor cell; on a built blast door, toggles it instead.
func select_at_cursor() -> void:
	if order_target.is_valid():
		order_target.call(Vector3i(cursor.x, cursor.y, level))
		return
	var door: DoorState = null if _base == null else DoorRules.find(_base, level, cursor)
	if door != null and door.is_built():
		door_toggled.emit(level, cursor)
		return
	select(item_at(cursor))


## True while a pan drag is in progress.
func is_dragging() -> bool:
	return _dragging


## Starts or ends a pan drag.
func set_dragging(on: bool) -> void:
	_dragging = on


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and not get_viewport().gui_is_drag_successful():
		staff_layer.assign.cancel()


func _on_resized() -> void:
	if _base == null:
		view.resize(size)
		return
	view.reset(Vector2(_base.grid_size) * BasePlanPainter.CELL, size)
	frame_rooms()


## The RoomDef with id [param def_id], or null.
func _def(def_id: StringName) -> RoomDef:
	var found: Variant = _defs.get(def_id)
	return found if found is RoomDef else null
