class_name MainMenu
extends Control
## The main menu the game opens on: Continue (the newest save, autosave included, with its day,
## staff and worlds; hidden when there is none), New game, Load, Scenarios (hidden while there
## are none), Settings and Quit, in large letters over a picture ([MenuBackdrop]): the buried
## Ring at first, then a world the newest save has visited, another one each time. Lists and
## settings open on a steel plate in the same place; Esc or (B) backs out of them. Nothing ticks
## behind it. A load that fails shows its reason here and the menu stays. Keyboard and gamepad
## move through the keys.
## Bible: docs/bible/art-and-audio.md#ui-and-typography,
## docs/bible/technical-architecture.md#architecture-overview

## The shell scene a game runs in.
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"
## The opening video a new game starts with; it opens the shell when it ends.
const OPENING_SCENE: String = "res://src/scenes/opening/opening_film.tscn"
## The loading screen a saved game or a scenario opens under; it opens the shell.
const LOADER_SCENE: String = "res://src/scenes/loading/game_loader.tscn"

## The words' distance from the left and the bottom or top edge, in pixels.
const MARGIN: Vector2 = Vector2(104, 72)
## The title's letters, before the interface scale, and the most that scale may grow the menu.
const TITLE_SIZE: int = 112
const MAX_SCALE: float = 1.2

## False in tests: choosing a game sets GameStart but does not change scene.
var changes_scene: bool = true
## The menu's keys.
var continue_button := MenuKey.new(&"MENU_CONTINUE")
var new_button := MenuKey.new(&"MENU_NEW_GAME")
var load_button := MenuKey.new(&"MENU_LOAD")
var scenarios_button := MenuKey.new(&"MENU_SCENARIOS")
var settings_button := MenuKey.new(&"MENU_SETTINGS")
var quit_button := MenuKey.new(&"MENU_QUIT")
## The reason a load failed, under the keys.
var message := Label.new()
## The picture behind the menu, and the name of the world in it.
var backdrop := MenuBackdrop.new()
var caption := Label.new()

## The save list behind Load.
var slots := SlotList.new()
## The scenario list behind Scenarios.
var scenarios := ScenarioList.new()
## The settings behind Settings.
var settings := MenuSettings.new()

var _title := Label.new()
var _keys := VBoxContainer.new()
var _plate := PausePlate.new()
var _plate_title: StringName = &""
var _newest: GameState = null
## The splash over the menu at start-up; null, or freed, once the menu shows.
var _splash: MenuSplash = null


func _init() -> void:
	name = &"MainMenu"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	_title.theme_type_variation = &"StencilLabel"
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_add_words(_title, Control.PRESET_TOP_LEFT)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	column.offset_left = MARGIN.x - MenuKey.INDENT
	column.offset_bottom = -MARGIN.y
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(column)
	column.add_child(_keys)
	for key: MenuKey in keys():
		key.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_keys.add_child(key)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size.x = 560
	message.visible = false
	column.add_child(message)
	_add_words(caption, Control.PRESET_BOTTOM_RIGHT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_build_plate()
	_connect_keys()


## The menu's keys, top to bottom.
func keys() -> Array[MenuKey]:
	return [
		continue_button, new_button, load_button, scenarios_button, settings_button, quit_button
	]


## The steel plate at the left that the lists and the settings open on.
func _build_plate() -> void:
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	middle.offset_left = MARGIN.x
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	middle.add_child(_plate)
	_plate.visible = false
	for page: Control in [slots, scenarios, settings]:
		page.visible = false
		page.custom_minimum_size.x = SettingsPages.KEY.x
		_plate.add_child(page)


func _connect_keys() -> void:
	continue_button.pressed.connect(continue_game)
	new_button.pressed.connect(new_game)
	load_button.pressed.connect(show_slots)
	scenarios_button.pressed.connect(show_scenarios)
	settings_button.pressed.connect(show_settings)
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	slots.slot_chosen.connect(func(slot: StringName) -> void: open_slot(slot))
	slots.cancelled.connect(show_keys)
	scenarios.scenario_chosen.connect(func(def: ScenarioDef) -> void: open_scenario(def))
	scenarios.cancelled.connect(show_keys)
	settings.closed.connect(show_keys)


## Puts [param label] over the picture in the corner [param corner], with a dark edge.
func _add_words(label: Label, corner: Control.LayoutPreset) -> void:
	label.set_anchors_and_offsets_preset(corner)
	label.add_theme_color_override(&"font_outline_color", MenuBackdrop.SHADE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	if corner == Control.PRESET_TOP_LEFT:
		label.position = MARGIN
		return
	label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	label.offset_right = -MARGIN.x
	label.offset_bottom = -MARGIN.y


func _ready() -> void:
	var ui_scale: float = Settings.get_float(&"display", &"ui_scale")
	theme = UiThemeBuilder.build(ui_scale)
	_size_words(minf(ui_scale, MAX_SCALE))
	RenderingServer.set_default_clear_color(UiPalette.GROUND)
	SimClock.stop()
	Audio.set_menu_open(true)
	_newest = _newest_state()
	refresh()
	_write_words()
	first_button().grab_focus.call_deferred()
	show_start_failure()
	_splash = MenuSplash.open_over(self)
	await _show_world()
	if is_instance_valid(_splash):
		_splash.let_go()


## Esc or (B) backs out of a list or the settings.
func _unhandled_input(event: InputEvent) -> void:
	if not _plate.visible or not event.is_action_pressed(&"ui_cancel"):
		return
	if settings.visible:
		settings.back()
	else:
		show_keys()
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_write_words()


func _size_words(ui_scale: float) -> void:
	_title.add_theme_font_size_override(&"font_size", roundi(TITLE_SIZE * ui_scale))
	_title.add_theme_color_override(&"font_color", UiPalette.TEXT)
	_title.add_theme_constant_override(&"line_spacing", roundi(-34 * ui_scale))
	_title.add_theme_constant_override(&"outline_size", roundi(8 * ui_scale))
	for label: Label in [caption, message]:
		label.add_theme_font_size_override(&"font_size", roundi(32 * ui_scale))
		label.add_theme_constant_override(&"outline_size", roundi(5 * ui_scale))
	message.add_theme_color_override(&"font_outline_color", MenuBackdrop.SHADE)
	message.add_theme_color_override(&"font_color", UiPalette.WARN)
	for key: MenuKey in keys():
		key.set_interface_scale(ui_scale)


## The words that are made, not only translated: the title on two lines, the newest save's line
## and the name of the world shown.
func _write_words() -> void:
	var words: PackedStringArray = tr(&"MENU_TITLE").rsplit(" ", true, 1)
	_title.text = "\n".join(words)
	continue_button.detail = "" if _newest == null else MenuWorlds.save_line(_newest)
	caption.text = _caption()
	_plate.title = tr(_plate_title).to_upper()
	_plate.queue_redraw()


func _caption() -> String:
	if backdrop.world_id.is_empty():
		return ""
	var place: String = LocationName.of(backdrop.world_id, _newest)
	var day: int = MenuWorlds.visited_day(_newest, backdrop.world_id)
	if day == 0:
		return place
	return "%s\n%s" % [place, tr(&"MENU_VISITED_DAY").format({"day": day})]


## The newest save's game, or null without one that loads.
func _newest_state() -> GameState:
	var found: Array[Dictionary] = SaveService.list_slots()
	if found.is_empty():
		return null
	var slot: StringName = found[0]["slot"]
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var loaded: Result = SaveService.load_file(SaveService.slot_path(slot), defs)
	return loaded.value if loaded.is_ok else null


## Puts a world the newest save has visited behind the menu, once the menu itself has been
## drawn: building one takes a moment, and the keys must answer meanwhile.
func _show_world() -> void:
	if _newest == null or not Station3D.is_enabled():
		return
	for _frame: int in 2:
		await get_tree().process_frame
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var state: GameState = _newest
	var galaxy: GalaxyCatalogue = await GalaxyAhead.make(state.worlds.galaxy_seed, defs, get_tree())
	if not GameSetup.build(state, defs, galaxy).is_ok:
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var last := StringName(str(Settings.get_value(&"menu", &"last_world")))
	var world: StringName = MenuWorlds.pick(MenuWorlds.visited(_newest), last, rng)
	if world.is_empty():
		return
	await backdrop.show_world(WorldFactRules.facts_for_id(_newest.galaxy, world))
	if is_instance_valid(_splash) and not _splash.is_clearing():
		backdrop.skip_fade()
	Settings.set_value(&"menu", &"last_world", String(world))
	_write_words()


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
	_open_plate(slots, &"MENU_LOAD")
	slots.show_mode(SlotList.Mode.LOAD)
	slots.first_focus().grab_focus.call_deferred()


## Shows the scenario list.
func show_scenarios() -> void:
	_open_plate(scenarios, &"MENU_SCENARIOS")
	scenarios.show_scenarios(Registry.scenarios())
	scenarios.first_focus().grab_focus.call_deferred()


## Shows the settings.
func show_settings() -> void:
	_open_plate(settings, &"MENU_SETTINGS")
	settings.show_keys()


## Shows [param page] alone on the plate, under [param title], in place of the keys.
func _open_plate(page: Control, title: StringName) -> void:
	for other: Control in [slots, scenarios, settings]:
		other.visible = other == page
	_plate_title = title
	_write_words()
	_plate.visible = true
	_keys.visible = false
	_title.visible = false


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


## Back from the plate to the menu's keys.
func show_keys() -> void:
	_plate.visible = false
	_keys.visible = true
	_title.visible = true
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


## Shows [param key]'s text under the keys.
func show_message(key: StringName) -> void:
	message.text = tr(key)
	message.visible = true


func _open_scene(path: String) -> void:
	if changes_scene and is_inside_tree():
		get_tree().change_scene_to_file.call_deferred(path)
