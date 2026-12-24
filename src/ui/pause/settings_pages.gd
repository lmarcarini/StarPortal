class_name SettingsPages
extends VBoxContainer
## The settings pages the pause menu and the main menu share: Gameplay (failure states, the team
## report, the portal key rail and the language), Graphics and Sound. One page shows at a time,
## or none; each ends in a Back key. Every control saves its setting at once.
## Bible: docs/bible/technical-architecture.md#input-accessibility-and-localisation

## A page's Back key was pressed.
signal back_pressed

## Size of a Back key, in pixels; the switches are as wide.
const KEY: Vector2 = Vector2(520, 56)

## The Failure states setting (M4c-15), on the Gameplay page.
var failure_toggle := LampSwitch.new()
## Opens the team report by itself when a team comes home (gameplay/auto_open_team_report).
var report_toggle := LampSwitch.new()
## Shows the portal view's key rail instead of the portal console (gameplay/gate_action_rail).
var rail_toggle := LampSwitch.new()
## The language row, on the Gameplay page.
var language := LanguagePanel.new()
## The Graphics page's settings.
var graphics := GraphicsPanel.new()
## The Sound page's settings.
var audio := AudioPanel.new()

var _pages: Dictionary[StringName, VBoxContainer] = {}
var _backs: Array[RefKey] = []


func _init() -> void:
	name = &"SettingsPages"
	visible = false
	var gameplay: VBoxContainer = _page(&"gameplay")
	gameplay.add_child(PauseMenuParts.heading(&"PAUSE_GAMEPLAY"))
	_switch(gameplay, failure_toggle, &"PAUSE_FAILURE_STATES", &"failure_states")
	_switch(gameplay, report_toggle, &"PAUSE_AUTO_TEAM_REPORT", &"auto_open_team_report")
	_switch(gameplay, rail_toggle, &"PAUSE_GATE_ACTION_RAIL", &"gate_action_rail")
	failure_toggle.toggled.connect(_on_failure_toggled)
	gameplay.add_child(language)
	_page(&"graphics").add_child(graphics)
	_page(&"sound").add_child(audio)
	var controls: Dictionary[StringName, Array] = {
		&"gameplay": [failure_toggle, report_toggle, rail_toggle] + language.get_buttons(),
		&"graphics": graphics.get_buttons(),
		&"sound": audio.get_controls(),
	}
	for id: StringName in _pages:
		var order: Array[Control] = []
		order.assign(controls[id])
		order.append(_back_key(_pages[id]))
		_link_focus(order)


## Shows page [param id] (&"gameplay", &"graphics" or &"sound") with its first control focused.
func show_page(id: StringName) -> void:
	hide_pages()
	visible = true
	_pages[id].visible = true
	var first: Control = _pages[id].find_children("*", "BaseButton", true, false)[0] as Control
	first.grab_focus.call_deferred()


## The page shown, or &"" when none is.
func shown_page() -> StringName:
	for id: StringName in _pages:
		if _pages[id].visible:
			return id
	return &""


## Hides every page.
func hide_pages() -> void:
	visible = false
	for page: VBoxContainer in _pages.values():
		page.visible = false


func _page(id: StringName) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = "%sPage" % String(id).capitalize()
	page.add_theme_constant_override(&"separation", 10)
	page.visible = false
	add_child(page)
	_pages[id] = page
	return page


func _back_key(page: VBoxContainer) -> RefKey:
	var key := RefKey.new()
	key.name = &"PauseBack"
	key.label = tr(&"PAUSE_BACK").to_upper()
	key.label_size = 20
	key.custom_minimum_size = KEY
	key.set_meta(&"ui_sound", &"back")
	key.pressed.connect(back_pressed.emit)
	page.add_child(key)
	_backs.append(key)
	return key


func _switch(
	page: VBoxContainer, toggle: LampSwitch, label: StringName, setting: StringName
) -> void:
	toggle.label = label
	toggle.custom_minimum_size = Vector2(KEY.x, 48)
	toggle.set_pressed_no_signal(Settings.get_bool(&"gameplay", setting))
	toggle.toggled.connect(func(on: bool) -> void: Settings.set_value(&"gameplay", setting, on))
	page.add_child(toggle)


## Tab order through [param order]; arrows follow the layout (the faders keep left and right
## for themselves).
func _link_focus(order: Array[Control]) -> void:
	for index: int in order.size() - 1:
		order[index].focus_next = order[index].get_path_to(order[index + 1])
		order[index + 1].focus_previous = order[index + 1].get_path_to(order[index])


## A running game takes the new failure rule at once (the switch has saved it by now).
func _on_failure_toggled(_on: bool) -> void:
	if SimClock.simulation != null:
		ShellBoot.apply_settings(SimClock.simulation)


## A new language rewrites the Back keys (upper-cased once, so they do not follow by themselves).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		for key: RefKey in _backs:
			key.label = tr(&"PAUSE_BACK").to_upper()
