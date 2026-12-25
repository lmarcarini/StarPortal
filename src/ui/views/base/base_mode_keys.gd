class_name BaseModeKeys
extends Control
## The Base tray's four tabs (interface-reference.md sections 8 and 11, base_console_modes): Build,
## Power, Staff and Security as words, the current one lit and underlined; Security is there once
## the base has a use for it. A press shows that sub-tab (the hidden [BaseSubTabs] still drives
## the modes).
## Bible: docs/content/interface-reference.md section 8

const LABELS: Dictionary[StringName, StringName] = {
	BaseSubTabs.BUILD: &"BASE_MODE_BUILD",
	BaseSubTabs.ENERGY: &"BASE_MODE_POWER",
	BaseSubTabs.STAFF: &"BASE_MODE_STAFF",
	BaseSubTabs.SECURITY: &"BASE_MODE_SECURITY",
}

## Pixels between two tabs.
const GAP: float = 28.0

var _tabs: BaseSubTabs = null
var _keys: Dictionary[StringName, RefKey] = {}


func _init() -> void:
	name = &"ModeKeys"
	z_index = 1
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for tab: StringName in LABELS:
		var key: RefKey = RefKey.new()
		key.name = String(LABELS[tab])
		key.label = LABELS[tab]
		key.label_size = 26
		key.skin = RefKey.Finish.WORD
		add_child(key)
		_keys[tab] = key


## Drives [param tabs].
func bind(tabs: BaseSubTabs) -> void:
	_tabs = tabs
	for tab: StringName in _keys:
		_keys[tab].pressed.connect(tabs.show_tab.bind(tab))
	refresh()


## The key of [param tab].
func get_key(tab: StringName) -> RefKey:
	return _keys[tab]


func _process(_delta: float) -> void:
	refresh()


## Lights the current mode's key.
func refresh() -> void:
	if _tabs == null:
		return
	var x: float = 0.0
	for tab: StringName in _keys:
		var key: RefKey = _keys[tab]
		key.style = RefPaint.KeyStyle.LIT if tab == _tabs.shown() else RefPaint.KeyStyle.STEEL
		key.visible = not _tabs.is_tab_hidden(BaseSubTabs.TABS.find(tab))
		if not key.visible:
			continue
		var words: RefText = RefText.make(RefText.LABEL, key.label_size, Color.WHITE, 1.0)
		key.position = Vector2(x, 0)
		key.size = Vector2(words.width(tr(key.label).capitalize()), 38)
		x += key.size.x + GAP
