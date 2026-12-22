class_name ShellBoot
extends RefCounted
## Small start-up helpers for the shell: the seed of a new game and the window's minimum size.
## Bible: docs/bible/technical-architecture.md#architecture-overview

## The main menu, where return_to_menu goes.
const MENU_SCENE: String = "res://src/scenes/main_menu/main_menu.tscn"


## [param new_game_seed] when set (tests), else one from the clock.
static func choose_seed(new_game_seed: int) -> int:
	if new_game_seed >= 0:
		return new_game_seed
	return int(Time.get_unix_time_from_system() * 1000.0)


## Sets [param window]'s minimum size to [param size] (nothing without a window).
static func apply_min_window_size(window: Window, size: Vector2i) -> void:
	if window != null:
		window.min_size = size


## Links [param buttons] into a ring (left/right wrap) with [param below] under each.
static func link_focus(buttons: Array[Button], below: Control) -> void:
	var count: int = buttons.size()
	for index: int in count:
		var button: Button = buttons[index]
		var previous: NodePath = button.get_path_to(buttons[(index - 1 + count) % count])
		var next: NodePath = button.get_path_to(buttons[(index + 1) % count])
		button.focus_neighbor_left = previous
		button.focus_previous = previous
		button.focus_neighbor_right = next
		button.focus_next = next
		button.focus_neighbor_top = NodePath(".")
		button.focus_neighbor_bottom = button.get_path_to(below)


## Adds [param menu] over [param shell] and joins it to the shell's save, load and menu.
## With [param switcher], also tells the Audio service the view and when the menu is open.
static func add_pause_menu(shell: Node, menu: PauseMenu, switcher: ViewSwitcher = null) -> void:
	shell.add_child(menu)
	if switcher != null:
		hook_audio(switcher, menu)
	menu.save_requested.connect(Callable(shell, &"save_slot"))
	menu.load_requested.connect(Callable(shell, &"load_slot"))
	menu.menu_requested.connect(Callable(shell, &"return_to_menu"))


## Joins the Audio service to [param switcher] (current view) and [param menu] (muffle while
## it is open). The hooks end with the shell; the menu muffle is cleared when it is freed.
static func hook_audio(switcher: ViewSwitcher, menu: PauseMenu) -> void:
	switcher.view_changed.connect(Audio.set_view)
	menu.visibility_changed.connect(func() -> void: Audio.set_menu_muffle(menu.visible))
	menu.tree_exiting.connect(Audio.set_menu_muffle.bind(false))
	Audio.set_view(switcher.current_view_id())


## Opens the Log book on the Office desk in [param view_switcher] (the log strip's Open).
static func open_log(view_switcher: ViewSwitcher) -> void:
	var office: OfficeView = view_switcher.get_view(ViewSwitcher.OFFICE) as OfficeView
	if office == null:
		return
	view_switcher.show_view(ViewSwitcher.OFFICE)
	office.open_log()


## Applies the settings the simulation reads to [param simulation]: Failure states (M4c-14).
static func apply_settings(simulation: Simulation) -> void:
	var on: bool = Settings.get_bool(&"gameplay", &"failure_states")
	simulation.state.outcome.enabled = on


## Adds the after-action report (M4c-13), the act card and the game over screen (M4c-15) over
## [param shell] and joins it to the shell's load and
## menu; returns it.
static func add_game_over(shell: Node) -> GameOverScreen:
	var screen := GameOverScreen.new()
	shell.add_child(screen)
	screen.load_requested.connect(Callable(shell, &"load_slot"))
	screen.menu_requested.connect(Callable(shell, &"return_to_menu"))
	shell.add_child(AfterActionReport.new())
	shell.add_child(ActCard.new())
	return screen


## The wire's own steps: [param step] &"rescue" opens [param rescue]'s window; &"report" opens
## the team report on the Gate of [param switcher].
static func wire_step(step: StringName, switcher: ViewSwitcher, rescue: RescueAlert) -> void:
	if step == &"rescue":
		rescue.open()
		return
	switcher.show_view(ViewSwitcher.GATE_ROOM)
	var gate: GameView = switcher.get_view(ViewSwitcher.GATE_ROOM)
	var team: TeamCard = gate.find_child("TeamCard", false, false) as TeamCard
	if team != null:
		team.pressed.emit()


## Tells [param frame]'s charge lamp which address is selected at the Gate of
## [param switcher].
static func link_charge_lamp(frame: Frame, switcher: ViewSwitcher) -> void:
	var gate: GateStationView = switcher.get_view(ViewSwitcher.GATE_ROOM) as GateStationView
	if gate != null:
		gate.get_console().target_changed.connect(frame.resources_plate.set_dial_target)
