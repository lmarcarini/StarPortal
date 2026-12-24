class_name MainMenu
extends Control
## The main menu the game opens on: Continue (the newest save, autosave included; hidden
## when there is none), New game, Load, Scenarios (hidden while there are none) and Quit.
## Nothing ticks behind it. A load that fails shows its reason here and the menu stays.
## Keyboard and gamepad move through the buttons; uses the interface theme.
## Bible: docs/bible/technical-architecture.md#architecture-overview,
## docs/content/interface-pass.md section 2

## The shell scene a game runs in.
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"
## The opening video a new game starts with; it opens the shell when it ends.
const OPENING_SCENE: String = "res://src/scenes/opening/opening_film.tscn"
## The loading screen a saved game or a scenario opens under; it opens the shell.
const LOADER_SCENE: String = "res://src/scenes/loading/game_loader.tscn"

## False in tests: choosing a game sets GameStart but does not change scene.
var changes_scene: bool = true
## The menu's buttons.
var continue_button := Button.new()
var new_button := Button.new()
var load_button := Button.new()
var scenarios_button := Button.new()
var quit_button := Button.new()
## The reason a load failed, under the buttons.
var message := Label.new()

## The save list behind Load.
var slots := SlotList.new()
## The scenario list behind Scenarios.
var scenarios := ScenarioList.new()

var _column := VBoxContainer.new()


func _init() -> void:
	name = &"MainMenu"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"PanelBezel"
	centre.add_child(panel)
	_column.add_theme_constant_override(&"separation", 10)
	_column.custom_minimum_size.x = 360
	panel.add_child(_column)
	var title := Label.new()
	title.text = &"MENU_TITLE"
	title.theme_type_variation = &"HeaderStrip"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(title)
	var labels: Dictionary[Button, StringName] = {
		continue_button: &"MENU_CONTINUE",
		new_button: &"MENU_NEW_GAME",
		load_button: &"MENU_LOAD",
		scenarios_button: &"MENU_SCENARIOS",
		quit_button: &"MENU_QUIT",
	}
	for button: Button in labels:
		button.text = labels[button]
		button.theme_type_variation = &"KeyButton"
		button.custom_minimum_size.y = 44
		_column.add_child(button)
	message.theme_type_variation = &"StencilLabel"
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.visible = false
	_column.add_child(message)
	slots.visible = false
	slots.slot_chosen.connect(func(slot: StringName) -> void: open_slot(slot))
	slots.cancelled.connect(show_keys)
	_column.add_child(slots)
	load_button.pressed.connect(show_slots)
	scenarios.visible = false
	scenarios.scenario_chosen.connect(func(def: ScenarioDef) -> void: open_scenario(def))
	scenarios.cancelled.connect(show_keys)
	_column.add_child(scenarios)
	scenarios_button.pressed.connect(show_scenarios)
	continue_button.pressed.connect(continue_game)
	new_button.pressed.connect(new_game)
	quit_button.pressed.connect(func() -> void: get_tree().quit())


func _ready() -> void:
	theme = UiThemeBuilder.build(Settings.get_float(&"display", &"ui_scale"))
	RenderingServer.set_default_clear_color(UiPalette.GROUND)
	SimClock.stop()
	Audio.set_menu_open(true)
	refresh()
	first_button().grab_focus.call_deferred()
	show_start_failure()


func _exit_tree() -> void:
	Audio.set_menu_open(false)


## Shows why the last game could not start (GameStart.failure), once.
func show_start_failure() -> void:
	if GameStart.failure.is_empty():
		return
	show_message(load_error_key(GameStart.failure))
	GameStart.failure = &""


## Shows Continue only with a save to continue and Scenarios only with scenarios; Load waits
## for the load list.
func refresh() -> void:
	continue_button.visible = not SaveService.list_slots().is_empty()
	load_button.visible = not SaveService.list_all_slots().is_empty()
	scenarios_button.visible = not Registry.scenarios().is_empty()


## Shows the save list to load from.
func show_slots() -> void:
	for button: Button in [continue_button, new_button, load_button, scenarios_button, quit_button]:
		button.visible = false
	slots.visible = true
	slots.show_mode(SlotList.Mode.LOAD)
	slots.first_focus().grab_focus.call_deferred()


## Shows the scenario list.
func show_scenarios() -> void:
	for button: Button in [continue_button, new_button, load_button, scenarios_button, quit_button]:
		button.visible = false
	scenarios.visible = true
	scenarios.show_scenarios(Registry.scenarios())
	scenarios.first_focus().grab_focus.call_deferred()


## Loads [param scenario]'s save and opens it, paused; on failure shows why and stays.
## Returns true when the game opened.
func open_scenario(scenario: ScenarioDef) -> bool:
	var result: Result = SaveService.load_file(scenario.save_path, GameDefs.from_registry(Registry))
	if not result.is_ok:
		show_message(load_error_key(result.error_code))
		return false
	var state: GameState = result.value
	GameStart.start_scenario(scenario.id, state)
	_open_scene(LOADER_SCENE)
	return true


## Back from a list to the menu's keys.
func show_keys() -> void:
	slots.visible = false
	scenarios.visible = false
	new_button.visible = true
	quit_button.visible = true
	refresh()
	first_button().grab_focus.call_deferred()


## The first visible button (Continue, or New game without saves).
func first_button() -> Button:
	return continue_button if continue_button.visible else new_button


## Starts a fresh game (paused, as always), through the opening video.
func new_game() -> void:
	GameStart.start_new()
	_open_scene(OPENING_SCENE)


## Loads the newest save; on failure shows why and stays on the menu.
func continue_game() -> void:
	var slots: Array[Dictionary] = SaveService.list_slots()
	if slots.is_empty():
		show_message(&"MENU_NO_SAVE")
		return
	var slot: StringName = slots[0]["slot"]
	open_slot(slot)


## Loads [param slot] and opens it; on failure shows why and stays on the menu. Returns true
## when the game opened.
func open_slot(slot: StringName) -> bool:
	var result: Result = SaveService.load_game(slot, GameDefs.from_registry(Registry))
	if not result.is_ok:
		show_message(load_error_key(result.error_code))
		return false
	var state: GameState = result.value
	GameStart.start_slot(slot, state)
	_open_scene(LOADER_SCENE)
	return true


## The message key for a failed load's [param error_code].
static func load_error_key(error_code: StringName) -> StringName:
	match error_code:
		&"missing_file":
			return &"UI_QUICK_SAVE_MISSING"
		&"old_format_version":
			return &"UI_LOAD_OLD_SAVE"
	return &"UI_LOAD_FAILED"


## Shows [param key]'s text under the buttons.
func show_message(key: StringName) -> void:
	message.text = tr(key)
	message.visible = true


func _open_scene(path: String) -> void:
	if changes_scene and is_inside_tree():
		get_tree().change_scene_to_file.call_deferred(path)
