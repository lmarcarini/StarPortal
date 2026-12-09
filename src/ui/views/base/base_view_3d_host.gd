class_name BaseView3DHost
extends Node
## Hosts the 3D base cut-away (M16-10) in the Base station's glass, in place of the 2D plan,
## while the display/base_3d setting is on; switching needs no restart. The 3D view is made
## the first time it is needed (never in a headless run). It follows the plan's level (the
## level keys, PageUp and PageDown all move it) and the simulation's base (a loaded game
## replaces it), and leaves Q and E to the room while one is being placed. The 2D plan stays
## under the 3D picture, unseen, and keeps all the interaction (M16-12): its view becomes a
## CameraZoomPan and its cell_picker a ray against the floor, so a click, the ghost, the DOOR
## tool, STAFF assign and the cursor run the same code as in 2D.
## Design: docs/content/base-3d.md section 2

const _SCENE: String = "res://src/scenes/base3d/base_view_3d.tscn"
const _SECTION: StringName = &"display"
const _KEY: StringName = &"base_3d"

var _plan: BasePlan
var _build: BaseBuild
var _view: BaseView3D = null
var _base: BaseState = null
var _level: int = 0
var _flat_view: ZoomPan = null


## Adds a host to [param view]'s tree, working on its plan and build controller.
static func attach(view: BaseView) -> BaseView3DHost:
	var host := BaseView3DHost.new()
	host.name = &"View3DHost"
	host._plan = view.get_plan()
	host._build = view.get_build()
	view.add_child(host)
	return host


## True when 3D is wanted and can be shown in this run.
static func wanted() -> bool:
	return DisplayServer.get_name() != "headless" and Settings.get_bool(_SECTION, _KEY)


func _ready() -> void:
	Settings.setting_changed.connect(_on_setting_changed)
	apply()


func _exit_tree() -> void:
	if Settings.setting_changed.is_connected(_on_setting_changed):
		Settings.setting_changed.disconnect(_on_setting_changed)


func _process(_delta: float) -> void:
	if _view != null and _view.visible:
		_sync()
		var drag: TokenDrag = _plan.staff_layer.drag
		_view.people.set_lifted(drag.person_id if drag.is_dragging() else &"")


## The 3D view, or null while it was never shown.
func get_view() -> BaseView3D:
	return _view


## Shows the 3D view or the 2D plan, as the setting says.
func apply() -> void:
	var on: bool = wanted()
	if on and _view == null:
		_view = (load(_SCENE) as PackedScene).instantiate() as BaseView3D
		_view.turn_blocked = _is_placing
		_plan.get_parent().add_child(_view)
		_add_overlays()
	if _view != null:
		_view.visible = on
	_link(on)
	if on:
		_sync()


func _add_overlays() -> void:
	var floor_shapes := PlanOverlay3D.new()
	floor_shapes.bind(_plan, _build)
	var tags := PlanTags.new()
	tags.bind(_view.camera, _plan)
	_view.add_overlays(floor_shapes, tags)


## Lets the plan work through the 3D view (on), or by its own zoom and pan (off).
func _link(on: bool) -> void:
	_plan.modulate.a = 0.0 if on else 1.0
	if on and not _plan.view.drives_camera():
		_flat_view = _plan.view
		_plan.view = CameraZoomPan.new(_view.camera, func() -> float: return _view.size.y)
		_plan.cell_picker = _pick
		_plan.staff_layer.person_picker = _pick_person
	elif not on and _flat_view != null:
		_plan.view = _flat_view
		_plan.cell_picker = Callable()
		_plan.staff_layer.person_picker = Callable()
		_flat_view = null
		_plan.view.resize(_plan.size)
		_plan.frame_rooms()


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


func _on_setting_changed(section: StringName, key: StringName, _value: Variant) -> void:
	if section == _SECTION and key == _KEY:
		apply()
