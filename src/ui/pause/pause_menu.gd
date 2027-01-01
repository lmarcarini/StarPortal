class_name PauseMenu
extends Control
## The pause menu over the game: Resume, Save, Load, the Gameplay, Graphics and Sound pages,
## Main menu, Quit to desktop. Each page holds its settings and a Back key (Esc or (B) backs
## out of it too); Gameplay has the failure states, the team report and the language.
## [br][br]
## The menu's pause is not the game's pause. The player's pause, the portal view and a call only
## stop the clock: people, the Ring and sounds go on. The menu stops the whole scene tree under
## it ([member SceneTree.paused]), whatever the clock was doing, and Resume gives it back as it
## was. The menu itself, the music and the UI sounds go on. It holds the clock too, so nothing
## that reads the clock takes it for running (a hold never undoes the player's own pause).
## Save and Load use the slot list; Load asks to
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
## The slot of the quick save and quick load keys, which the frozen shell cannot hear.
const QUICK_SLOT: StringName = &"quick"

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
## The Gameplay, Graphics and Sound pages (shared with the main menu).
var pages := SettingsPages.new()
## The Failure states setting (M4c-15), on the Gameplay page.
var failure_toggle: LampSwitch = pages.failure_toggle
## Opens the team report by itself when a team comes home, on the Gameplay page.
var report_toggle: LampSwitch = pages.report_toggle
## The confirm question and its Yes key.
var question := Label.new()
var yes_button := RefKey.new()
## The save list.
var slots := SlotList.new()
## The tick of the last save or load; the game has unsaved time when the clock is past it.
var saved_tick: int = -1

## The GRAPHICS page's settings.
var graphics: GraphicsPanel = pages.graphics
## The Sound page's settings.
var audio: AudioPanel = pages.audio
## The language row, on the Gameplay page.
var language: LanguagePanel = pages.language

var _keys := VBoxContainer.new()
var _labels: Dictionary[RefKey, StringName] = {}
var _confirm := HBoxContainer.new()
var _pending: Callable = Callable()


func _init() -> void:
	name = &"PauseMenu"
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	pages.back_pressed.connect(_show_keys)
	column.add_child(pages)
	_build_confirm(column)
	resume_button.pressed.connect(close)
	save_button.pressed.connect(_show_slots.bind(SlotList.Mode.SAVE))
	load_button.pressed.connect(_ask_load)
	gameplay_button.pressed.connect(show_page.bind(&"gameplay"))
	graphics_button.pressed.connect(show_page.bind(&"graphics"))
	sound_button.pressed.connect(show_page.bind(&"sound"))
	menu_button.pressed.connect(_ask.bind(&"PAUSE_CONFIRM_MENU", menu_requested.emit))
	quit_button.pressed.connect(_ask.bind(&"PAUSE_CONFIRM_QUIT", _quit))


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


## Shows settings page [param id] (&"gameplay", &"graphics" or &"sound") with its first
## control focused.
func show_page(id: StringName) -> void:
	_hide_all()
	pages.show_page(id)


## The settings page shown, or &"" on the main keys, a list or a question.
func shown_page() -> StringName:
	return pages.shown_page()


## Opens the menu: holds the clock and freezes everything under the menu.
func open() -> void:
	if visible:
		return
	visible = true
	SimClock.hold(HOLD)
	get_tree().paused = true
	_show_keys()


## Closes the menu: the game goes on exactly as it was (the clock only if it was running).
func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	SimClock.release(HOLD)


## A menu that leaves while open (back to the main menu) must not leave the tree frozen.
func _exit_tree() -> void:
	if visible:
		get_tree().paused = false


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
	elif visible and event.is_action_pressed(&"quick_save"):
		save_requested.emit(QUICK_SLOT)
	elif visible and event.is_action_pressed(&"quick_load"):
		_load(QUICK_SLOT)
	else:
		return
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
	pages.hide_pages()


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


func _quit() -> void:
	get_tree().quit()


## A new language rewrites the keys' labels (they are upper-cased once, so they do not
## follow by themselves).
func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSLATION_CHANGED:
		return
	for key: RefKey in _labels:
		key.label = tr(_labels[key]).to_upper()
