class_name BaseView3DHost
extends Node
## Hosts the 3D base cut-away (M16-10) in the Base station's glass, in place of the 2D plan,
## while the display/base_3d setting is on; switching needs no restart. The 3D view is made
## the first time it is needed (never in a headless run). It follows the plan's level (the
## level keys, PageUp and PageDown all move it) and the simulation's base (a loaded game
## replaces it), and leaves Q and E to the room while one is being placed.
## Design: docs/content/base-3d.md section 2

const _SCENE: String = "res://src/scenes/base3d/base_view_3d.tscn"
const _SECTION: StringName = &"display"
const _KEY: StringName = &"base_3d"

var _plan: BasePlan
var _build: BaseBuild
var _view: BaseView3D = null
var _base: BaseState = null
var _level: int = 0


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
	if _view != null:
		_view.visible = on
	_plan.visible = not on
	if on:
		_sync()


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
