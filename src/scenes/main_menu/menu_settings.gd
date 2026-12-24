class_name MenuSettings
extends VBoxContainer
## Settings on the main menu: a key for each of the pause menu's pages (Gameplay, Graphics,
## Sound) and the page chosen ([SettingsPages]).
## Bible: docs/bible/technical-architecture.md#input-accessibility-and-localisation

## The player is done with the settings.
signal closed

## The page keys in order: page id, label key (&"" is Back).
const KEYS: Dictionary[StringName, StringName] = {
	&"gameplay": &"PAUSE_GAMEPLAY_KEY",
	&"graphics": &"PAUSE_GRAPHICS",
	&"sound": &"PAUSE_SOUND",
	&"": &"PAUSE_BACK",
}

## The pages.
var pages := SettingsPages.new()

var _keys := VBoxContainer.new()
var _buttons: Dictionary[StringName, RefKey] = {}


func _init() -> void:
	name = &"MenuSettings"
	_keys.add_theme_constant_override(&"separation", 10)
	add_child(_keys)
	for page: StringName in KEYS:
		var key := RefKey.new()
		key.name = String(KEYS[page]).to_pascal_case()
		key.label_size = 20
		key.custom_minimum_size = SettingsPages.KEY
		if page.is_empty():
			key.set_meta(&"ui_sound", &"back")
			key.pressed.connect(closed.emit)
		else:
			key.pressed.connect(show_page.bind(page))
		_keys.add_child(key)
		_buttons[page] = key
	_label_keys()
	pages.back_pressed.connect(show_keys)
	add_child(pages)


## The key that opens page [param page].
func key_of(page: StringName) -> RefKey:
	return _buttons[page]


## Shows the page keys, the first one focused.
func show_keys() -> void:
	pages.hide_pages()
	_keys.visible = true
	_buttons[&"gameplay"].grab_focus.call_deferred()


## Shows page [param page].
func show_page(page: StringName) -> void:
	_keys.visible = false
	pages.show_page(page)


## Backs out of a page to its key, or out of the settings.
func back() -> void:
	if pages.shown_page().is_empty():
		closed.emit()
	else:
		show_keys()


func _label_keys() -> void:
	for page: StringName in _buttons:
		_buttons[page].label = tr(KEYS[page]).to_upper()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_label_keys()
