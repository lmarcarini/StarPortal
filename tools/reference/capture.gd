extends Node
## Captures the game in the three reference states at the window size (1920 x 1080 in
## scripts/reference.sh), the clock running at fast speed: gate_idle (SILL selected),
## gate_open (SILL dialled and open, send rail and mission sheet), the Drone over SILL with
## the Atmospheric sensor and the Long-range flight fitted (drone_flight in flight,
## drone_report landed with its readings; M11-05), SILL's location record in the Archive
## (record, then scrolled to its threats: record_threats; M11-06), other_station (Base) and
## the Base states base_build, base_power, base_staff and base_security (BaseCapture),
## the Lab (LabCapture),
## then the pause menu (pause_menu) and its confirm question (pause_confirm)
## and its save list (pause_saves).
## Writes <state>.png into REF_OUT (default build/reference/). Not part of the game: lives
## in tools/, never in src/.
## Reference: docs/content/interface-reference.md section 6

const SCENARIO: String = "res://data/scenarios/scenario_gate_station.json"
const SILL: StringName = &"world_sill"
const SETTLE_FRAMES: int = 24

var _shell: Node = null
var _frame: int = 0
var _step: int = 0
var _out: String = ""


func _ready() -> void:
	Station3D.force_enabled = OS.get_environment("REF_3D") == "1"
	Station3D.skip_lightmaps = true
	SaveService.saves_dir = "user://reference_saves"
	_out = OS.get_environment("REF_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://build/reference/")
	DirAccess.make_dir_recursive_absolute(_out)
	var loaded: Result = SaveService.load_file(SCENARIO, GameDefs.from_registry(Registry))
	var state: GameState = loaded.value
	GameStart.start_scenario(&"reference", state)
	var scene: PackedScene = load("res://src/scenes/shell/shell.tscn")
	_shell = scene.instantiate()
	add_child(_shell)


func _process(_delta: float) -> void:
	_frame += 1
	if _frame % SETTLE_FRAMES != 0:
		return
	var steps: Array[Callable] = [
		_to_idle,
		_shoot.bind("gate_idle"),
		_to_open,
		_shoot.bind("gate_open"),
		_to_drone_flight,
		_shoot.bind("drone_flight"),
		_to_drone_report,
		_shoot.bind("drone_report"),
		_close_drone,
		_to_record,
		_shoot.bind("record"),
		_scroll_record,
		_shoot.bind("record_threats"),
		_to_other,
		_shoot.bind("other_station"),
		_to_base.bind(BaseSubTabs.BUILD),
		_shoot.bind("base_build"),
		_to_base.bind(BaseSubTabs.ENERGY),
		_shoot.bind("base_power"),
		_to_base.bind(BaseSubTabs.STAFF),
		_shoot.bind("base_staff"),
		_to_base.bind(BaseSubTabs.SECURITY),
		_shoot.bind("base_security"),
		_to_lab,
		_shoot.bind("lab"),
		_to_pause,
		_shoot.bind("pause_menu"),
		_to_pause_confirm,
		_shoot.bind("pause_confirm"),
		_to_pause_saves,
		_shoot.bind("pause_saves"),
		get_tree().quit,
	]
	if _step < steps.size():
		steps[_step].call()
		_step += 1


func _switcher() -> ViewSwitcher:
	var switcher: Object = _shell.get("view_switcher")
	return switcher as ViewSwitcher


func _gate() -> GateStationView:
	_switcher().show_station(&"gate")
	return _switcher().get_view(ViewSwitcher.GATE_ROOM) as GateStationView


func _to_idle() -> void:
	SimClock.resume()
	SimClock.set_speed_index(ClockState.NORMAL_SPEED_INDEX + 1)
	for card: DestinationCard in _gate().get_rack().get_cards():
		if card.get_destination().world_id == SILL:
			card.selected.emit(card)


func _to_open() -> void:
	var gate_view: GateStationView = _gate()
	var sim: Simulation = SimClock.simulation
	var state: GameState = sim.state
	var galaxy: GalaxyCatalogue = state.galaxy
	state.power.stored_mwh = PowerRules.capacity_mwh(state)
	sim.submit(DialCommand.create(galaxy.address_of(SILL, galaxy.home().origin_glyph)))
	SimClock.step_ticks(state.balance.dial_duration_ticks + 1)
	gate_view.open_mission_sheet()


func _to_drone_flight() -> void:
	var gate_view: GateStationView = _gate()
	gate_view.get_mission_sheet().close()
	var state: GameState = SimClock.simulation.state
	for room: RoomState in state.base.rooms:
		if room.def_id == StartingBase.GATE_ROOM_DEF:
			for module: DroneRules.Module in [
				DroneRules.Module.SENSOR, DroneRules.Module.LONG_RANGE
			]:
				var item := InstallationState.new()
				item.def = DroneRules.MODULE_DEFS[module]
				room.installations.append(item)
	state.balance.drone_failure_percent = [0, 0, 0, 0]
	state.balance.drone_loss_percent = [0, 0, 0, 0]
	SimClock.pause()
	gate_view.get_rail().press(&"drone")
	SimClock.step_ticks(3)


func _to_drone_report() -> void:
	SimClock.step_ticks(DroneRules.flight_ticks(DroneRules.fitted(SimClock.simulation.state)))


func _close_drone() -> void:
	_gate().get_drone_screen().close()
	SimClock.resume()


func _to_record() -> void:
	_switcher().show_view(ViewSwitcher.ARCHIVE)
	(_switcher().get_view(ViewSwitcher.ARCHIVE) as ArchiveView).open_record(SILL)


func _scroll_record() -> void:
	var archive: ArchiveView = _switcher().get_view(ViewSwitcher.ARCHIVE) as ArchiveView
	var frame: Control = archive.get_worlds().get_report().get_frame()
	var scroll: ScrollContainer = frame.get_parent().get_parent() as ScrollContainer
	scroll.scroll_vertical = int(frame.size.y) + 240


func _to_other() -> void:
	_switcher().show_station(&"base")


func _to_base(mode: StringName) -> void:
	BaseCapture.furnish(SimClock.simulation.state)
	BaseCapture.show(_switcher(), mode)


func _to_lab() -> void:
	LabCapture.show(_switcher())


func _to_pause() -> void:
	var found: Object = _shell.get("pause_menu")
	var menu: PauseMenu = found as PauseMenu
	menu.open()


func _to_pause_confirm() -> void:
	var found: Object = _shell.get("pause_menu")
	var menu: PauseMenu = found as PauseMenu
	menu.quit_button.pressed.emit()


func _to_pause_saves() -> void:
	var found: Object = _shell.get("pause_menu")
	var menu: PauseMenu = found as PauseMenu
	menu.back()
	for slot: String in ["cairn_day_two", "before_the_dig"]:
		menu.save_button.pressed.emit()
		menu.slots.name_field.text = slot
		menu.slots.save_new()
	menu.save_button.pressed.emit()


func _shoot(state_name: String) -> void:
	get_viewport().gui_release_focus()
	await get_tree().process_frame
	await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(_out.path_join(state_name + ".png"))
	print("reference: wrote ", state_name)
