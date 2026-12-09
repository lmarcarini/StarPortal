extends Node3D
## Preview of the Base shell (M16-09): the starting base (plus one room under construction) on
## level 1, drawn by BaseShell3D under a three-quarter camera. Command line (after --):
## `--quarter=N` camera quarter 0..3, `--shot=path.png` saves a picture and quits.

const _TARGET: Vector3 = Vector3(48.0, 0.0, 27.0)
const _OFFSET: Vector3 = Vector3(34.0, 44.0, 34.0)

var _shell: BaseShell3D
var _camera: Camera3D
var _shot: String = ""


func _ready() -> void:
	var quarter: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--quarter="):
			quarter = int(arg.get_slice("=", 1))
		elif arg.begins_with("--shot="):
			_shot = arg.get_slice("=", 1)
	var base: BaseState = StartingBase.build(
		load("res://data/balance/balance_config.tres") as BalanceConfig
	)
	var lab: RoomState = base.add_room(&"room_research_lab", 1, Vector2i(20, 3))
	lab.build_ticks_left = 12
	var defs: Dictionary = {}
	for def: DefBase in Registry.get_all_of(RoomDef):
		defs[def.id] = def
	_shell = BaseShell3D.new()
	add_child(_shell)
	_shell.setup(base, defs, 1)
	_shell.set_quarter(quarter)
	_add_light_and_camera(quarter)
	if not _shot.is_empty():
		_capture()


func _add_light_and_camera(quarter: int) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0 - 90.0 * quarter, 0.0)
	sun.shadow_enabled = true
	add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = load("res://src/scenes/base3d/base_environment.tres")
	add_child(world)
	_camera = Camera3D.new()
	_camera.fov = 40.0
	add_child(_camera)
	_camera.position = _TARGET + Basis(Vector3.UP, -PI * 0.5 * quarter) * _OFFSET
	_camera.look_at(_TARGET)


func _capture() -> void:
	for i: int in 6:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(_shot)
	get_tree().quit()
