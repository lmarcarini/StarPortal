extends Node
## Captures the Base station of the starting base with display/base_3d on (M16-10). Run with
## xvfb-run, --rendering-driver opengl3 --resolution 1920x1080 and this scene's script as a
## main-scene node (see tools/m16/base_view_capture.tscn). Env BASE_VIEW_OUT: the png path;
## BASE_VIEW_QUARTER: turn the camera that many quarters first.

const SCENARIO: String = "res://data/scenarios/scenario_gate_station.json"

var _frame: int = 0
var _shell: Node = null


func _ready() -> void:
	Station3D.force_enabled = false
	Station3D.skip_lightmaps = true
	SaveService.saves_dir = "user://reference_saves"
	var loaded: Result = SaveService.load_file(SCENARIO, GameDefs.from_registry(Registry))
	var state: GameState = loaded.value
	GameStart.start_scenario(&"reference", state)
	Settings.set_value(&"display", &"base_3d", true)
	_shell = (load("res://src/scenes/shell/shell.tscn") as PackedScene).instantiate()
	add_child(_shell)


func _process(_delta: float) -> void:
	_frame += 1
	if _frame == 20:
		var found: Node = _shell.find_child("ViewSwitcher", true, false)
		(found as ViewSwitcher).show_station(&"base")
	elif _frame == 80:
		_shoot()


func _shoot() -> void:
	var quarters: int = int(OS.get_environment("BASE_VIEW_QUARTER"))
	for view: Node in _shell.find_children("*", "BaseView3D", true, false):
		(view as BaseView3D).camera.snap_to(quarters)
		(view as BaseView3D).shell.set_quarter(quarters)
	await get_tree().process_frame
	await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("BASE_VIEW_OUT"))
	Settings.set_value(&"display", &"base_3d", false)
	get_tree().quit()
