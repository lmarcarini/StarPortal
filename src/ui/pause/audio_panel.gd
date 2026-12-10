class_name AudioPanel
extends VBoxContainer
## The pause menu's AUDIO section: faders MASTER, EFFECTS, VOICE, AMBIENCE and MUSIC (0 to
## 100 %) and the lamp switch MUTE IN BACKGROUND. Each fader writes its audio/* setting as it
## moves (saved at once; the Audio service applies it live through Settings.setting_changed).
## Letting go of EFFECTS plays a click and of VOICE a short voice phrase, to judge the level by.
## Bible: docs/content/m17-sound.md section 6

## Fader order: setting key, label key.
const FADERS: Dictionary[StringName, StringName] = {
	&"master": &"AUDIO_MASTER",
	&"effects": &"AUDIO_EFFECTS",
	&"voice": &"AUDIO_VOICE",
	&"ambience": &"AUDIO_AMBIENCE",
	&"music": &"AUDIO_MUSIC",
}
## The sound a fader's release plays (the others have none).
const PREVIEWS: Dictionary[StringName, StringName] = {
	&"effects": &"ui_click",
	&"voice": &"voice_human_female",
}

var _faders: Dictionary[StringName, Fader] = {}
var _mute: LampSwitch = LampSwitch.new()


func _init() -> void:
	name = &"AudioPanel"
	add_theme_constant_override(&"separation", 8)
	add_child(PauseMenuParts.heading(&"AUDIO_TITLE"))
	for key: StringName in FADERS:
		var fader: Fader = Fader.new()
		fader.name = String(FADERS[key]).capitalize().replace(" ", "")
		fader.label = FADERS[key]
		add_child(fader)
		_faders[key] = fader
		fader.value_changed.connect(_on_fader_changed.bind(key))
		fader.released.connect(_on_fader_released.bind(key))
	_mute.name = &"MuteInBackground"
	_mute.label = &"AUDIO_MUTE_BACKGROUND"
	_mute.custom_minimum_size = Vector2(520, 48)
	_mute.toggled.connect(
		func(on: bool) -> void: Settings.set_value(&"audio", &"mute_unfocused", on)
	)
	add_child(_mute)
	refresh()


func _enter_tree() -> void:
	Settings.setting_changed.connect(_on_setting_changed)
	refresh()


func _exit_tree() -> void:
	Settings.setting_changed.disconnect(_on_setting_changed)


## The faders and the switch, top to bottom (the focus order).
func get_controls() -> Array[Control]:
	var out: Array[Control] = []
	for key: StringName in FADERS:
		out.append(_faders[key])
	out.append(_mute)
	return out


## The fader of setting [param key].
func fader(key: StringName) -> Fader:
	return _faders[key]


## The MUTE IN BACKGROUND switch.
func mute_switch() -> LampSwitch:
	return _mute


## Shows the settings as they are.
func refresh() -> void:
	for key: StringName in FADERS:
		_faders[key].set_value_no_signal(Settings.get_float(&"audio", key))
	_mute.set_pressed_no_signal(Settings.get_bool(&"audio", &"mute_unfocused"))
	_mute.queue_redraw()


func _on_fader_changed(value: float, key: StringName) -> void:
	Settings.set_value(&"audio", key, value)


func _on_fader_released(key: StringName) -> void:
	if PREVIEWS.has(key):
		Audio.play(PREVIEWS[key])


func _on_setting_changed(section: StringName, _key_name: StringName, _value: Variant) -> void:
	if section == &"audio":
		refresh()
