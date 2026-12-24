## The day-start autosave holds everything that midnight brought, the Log lines included.
## Bible: docs/bible/technical-architecture.md#save-system
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null
var _saves: String = ""


func before_test() -> void:
	_saves = SaveService.saves_dir
	SaveService.saves_dir = "user://test_autosave_%d" % Time.get_ticks_usec()
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 21
	ClassicStart.use_in_shell()
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()
	var dir: DirAccess = DirAccess.open(SaveService.saves_dir)
	if dir != null:
		for file_name: String in dir.get_files():
			DirAccess.remove_absolute(SaveService.saves_dir.path_join(file_name))
	DirAccess.remove_absolute(SaveService.saves_dir)
	SaveService.saves_dir = _saves


## The autosave holds the Log lines of the midnight it is taken at.
func test_the_autosave_has_that_midnights_log() -> void:
	SimClock.step_ticks(TimeMath.TICKS_PER_DAY - 1)
	SimClock.simulation.state.events.post(&"call_missed", [&"faction_committee"])
	SimClock.step_ticks(1)
	var logged: int = SimClock.simulation.state.operations_log.entries.size()
	var loaded: GameState = SaveService.load_game(&"autosave_1").value
	assert_int(logged).is_greater(0)
	assert_int(loaded.operations_log.entries.size()).is_equal(logged)
