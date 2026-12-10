## Tests for the audio drivers (M17-01): creation, binding to the simulation, base-class hooks.
## Each test builds its own AudioService (not the autoload) with follow_sim_clock off.
## Design: docs/content/m17-sound.md sections 2 and 3.
extends GdUnitTestSuite

const SWITCHER_SCENE: String = "res://src/ui/views/view_switcher.tscn"

var _audio: AudioService = null


## Records what the base class tells a driver.
class RecordingDriver:
	extends AudioDriver
	var binds: int = 0
	var unbinds: int = 0
	var updates: int = 0
	var first_update_just_bound: bool = false
	var views: Array[StringName] = []

	func _on_bind() -> void:
		binds += 1

	func _on_unbind() -> void:
		unbinds += 1

	func _update(_delta: float) -> void:
		updates += 1
		if updates == 1:
			first_update_just_bound = just_bound

	func on_view(view_id: StringName) -> void:
		views.append(view_id)


func before_test() -> void:
	_audio = AudioService.new()
	_audio.follow_sim_clock = false
	add_child(_audio)


func after_test() -> void:
	_audio.set_menu_muffle(false)
	_audio.set_focused(true)
	_audio.free()
	_audio = null


func _simulation() -> Simulation:
	return Simulation.new(GameState.new())


# --- drivers


func test_service_creates_one_driver_per_group() -> void:
	assert_int(_audio.drivers.size()).is_equal(6)
	for driver: AudioDriver in _audio.drivers:
		assert_object(driver.service).is_same(_audio)
		assert_object(driver.get_parent()).is_same(_audio)


func test_drivers_bind_and_unbind_with_the_simulation() -> void:
	var simulation: Simulation = _simulation()
	_audio.bind_simulation(simulation)
	assert_bool(_audio.is_bound()).is_true()
	for driver: AudioDriver in _audio.drivers:
		assert_object(driver.simulation).is_same(simulation)
		assert_object(driver.state()).is_same(simulation.state)
	_audio.bind_simulation(null)
	assert_bool(_audio.is_bound()).is_false()
	for driver: AudioDriver in _audio.drivers:
		assert_object(driver.simulation).is_null()


func test_unbinding_fades_out_loops() -> void:
	_audio.bind_simulation(_simulation())
	_audio.start_loop(&"test_loop", &"k")
	_audio.advance(1.0)
	_audio.bind_simulation(null)
	_audio.advance(0.5)
	assert_bool(_audio.is_loop_running(&"k")).is_false()


func test_driver_hooks_just_bound_listen_and_views() -> void:
	var driver := RecordingDriver.new()
	driver.service = _audio
	add_child(driver)
	var simulation: Simulation = _simulation()
	driver.bind(simulation)
	assert_int(driver.binds).is_equal(1)
	assert_bool(driver.just_bound).is_true()
	driver.listen(EventBus.speed_changed, Callable(self, &"_on_speed"))
	driver._process(0.016)
	driver._process(0.016)
	assert_int(driver.updates).is_equal(2)
	assert_bool(driver.first_update_just_bound).is_true()
	assert_bool(driver.just_bound).is_false()
	assert_bool(driver.is_sim_paused()).is_true()
	driver.on_view(&"base")
	assert_array(driver.views).contains_exactly([&"base"])
	driver.unbind()
	assert_int(driver.unbinds).is_equal(1)
	assert_bool(EventBus.speed_changed.is_connected(Callable(self, &"_on_speed"))).is_false()
	driver._process(0.016)
	assert_int(driver.updates).is_equal(2)
	driver.free()


func test_set_view_reaches_drivers_and_the_signal() -> void:
	var driver := RecordingDriver.new()
	driver.service = _audio
	add_child(driver)
	_audio.drivers.append(driver)
	var seen: Array[StringName] = []
	_audio.view_changed.connect(seen.append)
	_audio.set_view(&"research")
	assert_array(driver.views).contains_exactly([&"research"])
	assert_array(seen).contains_exactly([&"research"])
	_audio.drivers.erase(driver)
	driver.free()


func _on_speed(_index: int) -> void:
	pass


## ShellBoot.hook_audio joins the autoload to the view switcher and the pause menu.
func test_shell_hook_sends_views_and_menu_muffle_to_the_autoload() -> void:
	var switcher: ViewSwitcher = (load(SWITCHER_SCENE) as PackedScene).instantiate() as ViewSwitcher
	var menu := PauseMenu.new()
	add_child(switcher)
	add_child(menu)
	ShellBoot.hook_audio(switcher, menu)
	switcher.view_changed.emit(&"research")
	assert_str(Audio.current_view()).is_equal("research")
	menu.visible = true
	assert_bool(AudioBuses.is_effect_on(&"World", AudioBuses.MUFFLE_EFFECT)).is_true()
	menu.visible = false
	assert_bool(AudioBuses.is_effect_on(&"World", AudioBuses.MUFFLE_EFFECT)).is_false()
	menu.visible = true
	menu.free()
	assert_bool(AudioBuses.is_effect_on(&"World", AudioBuses.MUFFLE_EFFECT)).is_false()
	switcher.free()
	Audio.set_view(&"")
