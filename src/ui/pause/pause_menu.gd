class_name PauseMenu
extends Control
## The pause menu over the game: Resume, Save, Load, the Gameplay, Graphics and Sound pages,
## Main menu, Quit to desktop. Each page holds its settings and a Back key (Esc or (B) backs
## out of it too); Gameplay has the failure states, the team report and the language. Opening it
## holds the clock (a hold never undoes the player's own pause, so a paused game stays paused)
## and Resume releases it at the speed it had. Save and Load use the slot list; Load asks to
## confirm when the game has time since its last save; Main menu and Quit ask to confirm.
## The shell opens it on pause_menu (Esc, gamepad Start) when nothing else took that key.
## Bible: docs/bible/technical-architecture.md#save-and-load (M4.6-02)

## Load [param slot] (the shell restarts the game from it).
signal load_requested(slot: StringName)
## Save into [param slot].
signal save_requested(slot: StringName)
## Back to the main menu.
signal menu_requested

## The SimClock hold reason while the menu is open.
const HOLD: StringName = &"pause_menu"

## Size of a main key, in pixels.
const KEY: Vector2 = Vector2(520, 56)

## The menu's keys (steel keys of the interface reference; Resume amber).
var resume_button := RefKey.new()
var save_button := RefKey.new()
var load_button := RefKey.new()
var menu_button := RefKey.new()
var quit_button := RefKey.new()
## The keys that open the settings pages.
var gameplay_button := RefKey.new()
var graphics_button := RefKey.new()
var sound_button := RefKey.new()
## The Failure states setting (M4c-15), on the Gameplay page.
var failure_toggle := LampSwitch.new()
## Opens the team report by itself when a team comes home (gameplay/auto_open_team_report).
var report_toggle := LampSwitch.new()
## Shows the portal view's key rail instead of the portal console (gameplay/gate_action_rail).
var rail_toggle := LampSwitch.new()
## The confirm question and its Yes key.
var question := Label.new()
var yes_button := RefKey.new()
## The save list.
var slots := SlotList.new()
## The tick of the last save or load; the game has unsaved time when the clock is past it.
var saved_tick: int = -1

## The GRAPHICS page's settings.
var graphics := GraphicsPanel.new()
## The Sound page's settings.
var audio := AudioPanel.new()
## The language row, on the Gameplay page.
var language := LanguagePanel.new()

var _keys := VBoxContainer.new()
var _labels: Dictionary[RefKey, StringName] = {}
var _pages: Dictionary[StringName, VBoxContainer] = {}
var _confirm := HBoxContainer.new()
var _pending: Callable = Callable()


func _init() -> void:
	name = &"PauseMenu"
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(UiPalette.GROUND, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PausePlate.new()
	centre.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	panel.add_child(column)
	_build_keys(column)
	slots.visible = false
	slots.cancelled.connect(_show_keys)
	slots.slot_chosen.connect(_on_slot_chosen)
	column.add_child(slots)


func _build_keys(column: VBoxContainer) -> void:
	_keys.add_theme_constant_override(&"separation", 10)
	var labels: Dictionary[RefKey, StringName] = {
		resume_button: &"PAUSE_RESUME",
		save_button: &"PAUSE_SAVE",
		load_button: &"PAUSE_LOAD",
		gameplay_button: &"PAUSE_GAMEPLAY_KEY",
		graphics_button: &"PAUSE_GRAPHICS",
		sound_button: &"PAUSE_SOUND",
		menu_button: &"MENU_RETURN",
		quit_button: &"PAUSE_QUIT",
	}
	for button: RefKey in labels:
		_style_key(button, labels[button], KEY)
		_keys.add_child(button)
	resume_button.style = RefPaint.KeyStyle.AMBER
	resume_button.set_meta(&"ui_sound", &"back")
	column.add_child(_keys)
	_build_pages(column)
	_build_confirm(column)
	resume_button.pressed.connect(close)
	save_button.pressed.connect(_show_slots.bind(SlotList.Mode.SAVE))
	load_button.pressed.connect(_ask_load)
	gameplay_button.pressed.connect(show_page.bind(&"gameplay"))
	graphics_button.pressed.connect(show_page.bind(&"graphics"))
	sound_button.pressed.connect(show_page.bind(&"sound"))
	menu_button.pressed.connect(_ask.bind(&"PAUSE_CONFIRM_MENU", menu_requested.emit))
	quit_button.pressed.connect(_ask.bind(&"PAUSE_CONFIRM_QUIT", _quit))


## The settings pages: Gameplay (switches and language), Graphics, Sound; each ends in Back.
func _build_pages(column: VBoxContainer) -> void:
	var gameplay: VBoxContainer = _page(column, &"gameplay")
	gameplay.add_child(PauseMenuParts.heading(&"PAUSE_GAMEPLAY"))
	_switch(gameplay, failure_toggle, &"PAUSE_FAILURE_STATES", &"failure_states")
	failure_toggle.toggled.connect(_on_failure_toggled)
	_switch(gameplay, report_toggle, &"PAUSE_AUTO_TEAM_REPORT", &"auto_open_team_report")
	report_toggle.toggled.connect(
		func(on: bool) -> void: Settings.set_value(&"gameplay", &"auto_open_team_report", on)
	)
	_switch(gameplay, rail_toggle, &"PAUSE_GATE_ACTION_RAIL", &"gate_action_rail")
	rail_toggle.toggled.connect(
		func(on: bool) -> void: Settings.set_value(&"gameplay", &"gate_action_rail", on)
	)
	gameplay.add_child(language)
	_page(column, &"graphics").add_child(graphics)
	_page(column, &"sound").add_child(audio)
	var controls: Dictionary[StringName, Array] = {
		&"gameplay": [failure_toggle, report_toggle, rail_toggle] + language.get_buttons(),
		&"graphics": graphics.get_buttons(),
		&"sound": audio.get_controls(),
	}
	for id: StringName in _pages:
		var back_key := RefKey.new()
		_style_key(back_key, &"PAUSE_BACK", KEY)
		back_key.set_meta(&"ui_sound", &"back")
		back_key.pressed.connect(_show_keys)
		_pages[id].add_child(back_key)
		var order: Array[Control] = []
		order.assign(controls[id])
		order.append(back_key)
		_link_focus(order)


func _page(column: VBoxContainer, id: StringName) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = "%sPage" % String(id).capitalize()
	page.add_theme_constant_override(&"separation", 10)
	page.visible = false
	column.add_child(page)
	_pages[id] = page
	return page


## Tab order through [param order]; arrows follow the layout (the faders keep left and right
## for themselves).
func _link_focus(order: Array[Control]) -> void:
	for index: int in order.size() - 1:
		order[index].focus_next = order[index].get_path_to(order[index + 1])
		order[index + 1].focus_previous = order[index + 1].get_path_to(order[index])


func _build_confirm(column: VBoxContainer) -> void:
	PauseMenuParts.style_question(question)
	column.add_child(question)
	_confirm.add_theme_constant_override(&"separation", 10)
	_style_key(yes_button, &"PAUSE_YES", Vector2(255, 56))
	yes_button.style = RefPaint.KeyStyle.HAZARD
	yes_button.set_meta(&"ui_sound", &"select")
	yes_button.pressed.connect(_on_yes)
	_confirm.add_child(yes_button)
	var no := RefKey.new()
	_style_key(no, &"PAUSE_NO", Vector2(255, 56))
	no.pressed.connect(_show_keys)
	no.set_meta(&"ui_sound", &"back")
	_confirm.add_child(no)
	column.add_child(_confirm)


func _style_key(key: RefKey, label: StringName, key_size: Vector2) -> void:
	key.name = String(label).capitalize().replace(" ", "")
	key.label = tr(label).to_upper()
	key.label_size = 20
	key.custom_minimum_size = key_size
	_labels[key] = label


func _switch(
	page: VBoxContainer, toggle: LampSwitch, label: StringName, setting: StringName
) -> void:
	toggle.label = label
	toggle.custom_minimum_size = Vector2(KEY.x, 48)
	toggle.set_pressed_no_signal(Settings.get_bool(&"gameplay", setting))
	page.add_child(toggle)


## Shows settings page [param id] (&"gameplay", &"graphics" or &"sound") with its first
## control focused.
func show_page(id: StringName) -> void:
	_hide_all()
	_pages[id].visible = true
	var first: Control = _pages[id].find_children("*", "BaseButton", true, false)[0] as Control
	first.grab_focus.call_deferred()


## The settings page shown, or &"" on the main keys, a list or a question.
func shown_page() -> StringName:
	for id: StringName in _pages:
		if _pages[id].visible:
			return id
	return &""


## Opens the menu and holds the clock.
func open() -> void:
	if visible:
		return
	visible = true
	SimClock.hold(HOLD)
	_show_keys()


## Closes the menu and releases the clock (it runs again only if it was running).
func close() -> void:
	if not visible:
		return
	visible = false
	SimClock.release(HOLD)


## True while open.
func is_open() -> bool:
	return visible


## Esc or (B) inside the menu: backs out of a list, a question or a page, else resumes.
func back() -> void:
	if slots.visible or _confirm.visible or not shown_page().is_empty():
		_show_keys()
	else:
		close()


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause_menu"):
		back()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if (
		visible
		and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause_menu"))
	):
		back()
		get_viewport().set_input_as_handled()


func _show_keys() -> void:
	_hide_all()
	_keys.visible = true
	resume_button.grab_focus.call_deferred()


func _hide_all() -> void:
	_keys.visible = false
	slots.visible = false
	_confirm.visible = false
	question.visible = false
	for page: VBoxContainer in _pages.values():
		page.visible = false


func _show_slots(mode: SlotList.Mode) -> void:
	_hide_all()
	slots.visible = true
	slots.show_mode(mode)
	slots.first_focus().grab_focus.call_deferred()


func _ask(key: StringName, then: Callable) -> void:
	_pending = then
	_hide_all()
	question.text = tr(key)
	question.visible = true
	_confirm.visible = true
	yes_button.grab_focus.call_deferred()


func _ask_load() -> void:
	_show_slots(SlotList.Mode.LOAD)


func _on_slot_chosen(slot: StringName) -> void:
	if slots.mode() == SlotList.Mode.LOAD:
		var simulation: Simulation = SimClock.simulation
		if simulation != null and simulation.state.clock.tick != saved_tick:
			_ask(&"PAUSE_CONFIRM_LOAD", _load.bind(slot))
			return
		_load(slot)
		return
	save_requested.emit(slot)
	_show_keys()


func _load(slot: StringName) -> void:
	close()
	load_requested.emit(slot)


func _on_yes() -> void:
	var then: Callable = _pending
	_pending = Callable()
	if then.is_valid():
		then.call()


func _on_failure_toggled(on: bool) -> void:
	Settings.set_value(&"gameplay", &"failure_states", on)
	if SimClock.simulation != null:
		ShellBoot.apply_settings(SimClock.simulation)


func _quit() -> void:
	get_tree().quit()


## A new language rewrites the keys' labels (they are upper-cased once, so they do not
## follow by themselves).
func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSLATION_CHANGED:
		return
	for key: RefKey in _labels:
		key.label = tr(_labels[key]).to_upper()
