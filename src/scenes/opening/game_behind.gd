class_name GameBehind
extends Node
## Opens the game out of sight, under the opening film, so the film ends on a game that is ready:
## loads the shell without stopping the picture, lets it draw its views once (ViewWarmUp), then
## holds it still and silent until [method reveal]. The shell is the scene in play after that.
## Bible: docs/bible/technical-architecture.md#signals-and-scenes

## Frames the game draws after it is let go, before it is shown.
const SETTLE_FRAMES: int = 2

## The game, once it stands ready; null before that, and when it could not start.
var shell: Node = null

var _still: Dictionary[SubViewport, SubViewport.UpdateMode] = {}


## Loads and starts the game. Returns true once it is ready and held; false when it could not
## start (the shell is on its way back to the menu, which shows why).
func prepare() -> bool:
	ResourceLoader.load_threaded_request(MainMenu.SHELL_SCENE)
	while _status() == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var scene := ResourceLoader.load_threaded_get(MainMenu.SHELL_SCENE) as PackedScene
	if scene == null:
		push_error("GameBehind: cannot load %s" % MainMenu.SHELL_SCENE)
		return false
	Audio.follow_sim_clock = false
	var made: Node = scene.instantiate()
	get_tree().root.add_child(made)
	if GameStart.failure != &"":
		made.queue_free()
		Audio.follow_sim_clock = true
		return false
	shell = made
	while shell.has_node(^"ViewWarmUp"):
		await get_tree().process_frame
	_hold()
	return true


## Lets the game go on, still covered; returns once it has drawn itself. It is now the scene in
## play, and its sounds start.
func reveal() -> void:
	shell.process_mode = Node.PROCESS_MODE_INHERIT
	for viewport: SubViewport in _still:
		if is_instance_valid(viewport):
			viewport.render_target_update_mode = _still[viewport]
	_still.clear()
	get_tree().current_scene = shell
	for _frame: int in SETTLE_FRAMES:
		await get_tree().process_frame
	Audio.follow_sim_clock = true


func _exit_tree() -> void:
	Audio.follow_sim_clock = true


## Stops the game's nodes and its 3D pictures: the film gets the whole machine.
func _hold() -> void:
	shell.process_mode = Node.PROCESS_MODE_DISABLED
	for node: Node in shell.find_children("*", "SubViewport", true, false):
		var viewport := node as SubViewport
		_still[viewport] = viewport.render_target_update_mode
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _status() -> ResourceLoader.ThreadLoadStatus:
	return ResourceLoader.load_threaded_get_status(MainMenu.SHELL_SCENE)
