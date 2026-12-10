class_name LanguagePanel
extends VBoxContainer
## The pause menu's language row (Gameplay page): LANGUAGE over three keys, SYSTEM, English
## and Português, the chosen one amber. A press writes gameplay/language, which saves at once
## and switches the game's text live (LocaleSetting through the Settings service).
## Bible: docs/content/interface-reference.md section 3

## Key size, in pixels.
const KEY: Vector2 = Vector2(168, 56)

var _keys: Dictionary[String, RefKey] = {}


func _init() -> void:
	name = &"LanguagePanel"
	add_theme_constant_override(&"separation", 8)
	add_child(PauseMenuParts.heading(&"PAUSE_LANGUAGE"))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	add_child(row)
	for locale: String in LocaleSetting.LOCALES:
		var key: RefKey = RefKey.new()
		key.name = "Locale_%s" % ("system" if locale.is_empty() else locale)
		key.label = LocaleSetting.NAMES[locale]
		key.label_size = 18
		key.custom_minimum_size = KEY
		key.pressed.connect(choose.bind(locale))
		row.add_child(key)
		_keys[locale] = key
	refresh()


func _enter_tree() -> void:
	Settings.setting_changed.connect(_on_setting_changed)


func _exit_tree() -> void:
	Settings.setting_changed.disconnect(_on_setting_changed)


## Picks [param locale] (one of LocaleSetting.LOCALES).
func choose(locale: String) -> void:
	Settings.set_value(&"gameplay", &"language", locale)
	refresh()


## The chosen value of gameplay/language.
func chosen() -> String:
	return str(Settings.get_value(&"gameplay", &"language"))


## The keys in focus order.
func get_buttons() -> Array[Button]:
	var out: Array[Button] = []
	for locale: String in LocaleSetting.LOCALES:
		out.append(_keys[locale])
	return out


## Lights the chosen key amber.
func refresh() -> void:
	var current: String = chosen()
	for locale: String in _keys:
		_keys[locale].style = (
			RefPaint.KeyStyle.AMBER if locale == current else RefPaint.KeyStyle.STEEL
		)


func _on_setting_changed(section: StringName, key: StringName, _value: Variant) -> void:
	if section == &"gameplay" and key == &"language":
		refresh()
