class_name BaseView3DHost
extends Node
## Hosts the 3D base cut-away in the Base station's glass (M16-10, made the only Base view in
## M16-19). The 3D view is made when the host enters the tree (never in a headless run, where
## the plan keeps its own zoom and pan). It follows the plan's level (the level keys, PageUp
## and PageDown all move it) and the simulation's base (a loaded game replaces it), and
## leaves Q and E to the room while one is being placed. The 2D plan stays under the 3D
## picture, unseen, and keeps all the interaction (M16-12): its view becomes a CameraZoomPan
## and its cell_picker a ray against the floor, so a click, the ghost, the DOOR tool, STAFF
## assign and the cursor run the same code they always did. Hovering a person's figure shows
## their PersonCard; clicking one pins it (playtest 2026-12-09).
## Design: docs/content/base-3d.md section 2

const _SCENE: String = "res://src/scenes/base3d/base_view_3d.tscn"

## The STAFF mode's card: a person on it needs no second card at their figure.
var staff_card: StaffCard = null

var _plan: BasePlan
var _build: BaseBuild
var _view: BaseView3D = null
var _base: BaseState = null
var _level: int = 0
var _card: PersonCard = null


## Adds a host to [param view]'s tree, working on its plan and build controller.
static func attach(view: BaseView) -> BaseView3DHost:
	var host := BaseView3DHost.new()
	host.name = &"View3DHost"
	host._plan = view.get_plan()
	host._build = view.get_build()
	view.add_child(host)
	return host


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_view = (load(_SCENE) as PackedScene).instantiate() as BaseView3D
	_view.turn_blocked = _is_placing
	_plan.get_parent().add_child(_view)
	_add_overlays()
	_card = PersonCard.new()
	_view.add_child(_card)
	_link()
	_sync()


func _process(_delta: float) -> void:
	if _view != null:
		_sync()
		var drag: TokenDrag = _plan.staff_layer.drag
		_view.people.set_lifted(drag.person_id if drag.is_dragging() else &"")
		_follow_card()


## Pins the card of the person clicked (unpins on a click on nothing). Never takes the click:
## the plan still selects the room under it.
func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if _card == null or click == null or not click.pressed:
		return
	if click.button_index != MOUSE_BUTTON_LEFT or not _view.is_visible_in_tree():
		return
	var local: Vector2 = _view.get_local_mouse_position()
	if Rect2(Vector2.ZERO, _view.size).has_point(local):
		_card.click(_view.people.person_at(local))


## The person card (null while the 3D view was never made).
func get_card() -> PersonCard:
	return _card


func _follow_card() -> void:
	var simulation: Simulation = SimClock.simulation
	var local: Vector2 = _view.get_local_mouse_position()
	var inside: bool = Rect2(Vector2.ZERO, _view.size).has_point(local)
	var hovered: StringName = _view.people.person_at(local) if inside else &""
	var told: StringName = staff_card.shown_person() if staff_card != null else &""
	if told != &"" and hovered == told:
		hovered = &""
	if told != &"" and _card.pinned() == told:
		_card.click(&"")
	var at: Vector2 = local
	var pinned: PersonFigure = _view.people.figure_of(_card.pinned())
	if pinned != null and pinned.visible and not _view.camera.is_position_behind(pinned.shown):
		at = _view.camera.unproject_position(pinned.shown)
	var state: GameState = simulation.state if simulation != null else null
	_card.follow(state, hovered, at, Rect2(Vector2.ZERO, _view.size))


## The 3D view, or null while it was never shown.
func get_view() -> BaseView3D:
	return _view


## The middle of room [param id] on the screen, or Vector2.INF when it is not on the shown level
## or there is no 3D view.
func room_point(id: StringName) -> Vector2:
	if _view == null or _base == null:
		return Vector2.INF
	var room: RoomState = _base.find_room(id)
	var def: RoomDef = null if room == null else _room_defs().get(room.def_id)
	if def == null or room.level != _plan.level:
		return Vector2.INF
	var cells: Rect2i = BaseRules.footprint(room, def)
	var middle: Vector2 = Vector2(cells.position) + Vector2(cells.size - Vector2i.ONE) * 0.5
	var spot: Vector3 = Vector3(middle.x, 0.0, middle.y) * BaseKit.CELL_M
	return _view.get_global_transform() * _view.camera.unproject_position(spot)


## Builds the level while the Base is still hidden and returns the viewport it renders into, to
## be drawn once so its first visit does not stop to prepare it (ViewWarmUp); null while there is
## no 3D view.
func warm_up() -> SubViewport:
	if _view == null:
		return null
	_sync()
	return _view.get_viewport_3d()


func _add_overlays() -> void:
	var floor_shapes := PlanOverlay3D.new()
	floor_shapes.bind(_plan, _build)
	var tags := PlanTags.new()
	tags.bind(_view.camera, _plan)
	_view.add_overlays(floor_shapes, tags)


## Lets the plan work through the 3D view: its zoom and pan drive the camera, its cells are
## picked by a ray, and it paints nothing itself.
func _link() -> void:
	_plan.modulate.a = 0.0
	_plan.view = CameraZoomPan.new(_view.camera, func() -> float: return _view.size.y)
	_plan.cell_picker = _pick
	_plan.staff_layer.person_picker = _pick_person


## The floor position under [param point] (plan coordinates), in cell units.
func _pick(point: Vector2) -> Vector2:
	var global: Vector2 = _plan.get_global_transform() * point
	return PlanPicker.spot(_view.camera, _view.get_global_transform().affine_inverse() * global)


## The person whose figure is under [param point] (plan coordinates), or &"".
func _pick_person(point: Vector2) -> StringName:
	var global: Vector2 = _plan.get_global_transform() * point
	return _view.people.person_at(_view.get_global_transform().affine_inverse() * global)


func _sync() -> void:
	var simulation: Simulation = SimClock.simulation
	if simulation == null:
		return
	var base: BaseState = simulation.state.base
	if base != _base:
		_base = base
		_level = _plan.level
		_view.setup(base, _room_defs(), _level)
	elif _plan.level != _level:
		_level = _plan.level
		_view.show_level(_level)


func _room_defs() -> Dictionary:
	var defs: Dictionary = {}
	for def: DefBase in Registry.get_all_of(RoomDef):
		defs[def.id] = def
	return defs


func _is_placing() -> bool:
	return _build != null and _build.get_ghost().is_placing()
