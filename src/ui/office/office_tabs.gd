class_name OfficeTabs
extends Control
## The dividers down the window's right edge while a folder lies on the desk: one per section, so
## another opens without going back to the desk. Each shows a symbol, and its name only while it is
## pointed at; the open one is joined to the folder. A red count says how much waits there.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## A tab was opened: [param section] is one of [constant SECTIONS].
signal tab_opened(section: StringName)

## The sections, top to bottom.
const SECTIONS: Array[StringName] = [
	&"requests",
	&"personnel",
	&"worlds",
	&"documents",
	&"factions",
	&"artefacts",
	&"log",
	&"finances"
]
const ICONS: Dictionary[StringName, StringName] = {
	&"requests": &"list",
	&"personnel": &"team",
	&"worlds": &"pin",
	&"documents": &"paper",
	&"factions": &"flag",
	&"artefacts": &"gem",
	&"log": &"book",
	&"finances": &"funds",
}
const NAMES: Dictionary[StringName, StringName] = {
	&"requests": &"DESK_BOARD_TITLE",
	&"personnel": &"DESK_DRAWER_PERSONNEL",
	&"worlds": &"DESK_DRAWER_WORLDS",
	&"documents": &"DESK_DRAWER_DOCUMENTS",
	&"factions": &"DESK_DRAWER_FACTIONS",
	&"artefacts": &"DESK_DRAWER_ARTEFACTS",
	&"log": &"DESK_DRAWER_LOG",
	&"finances": &"COMMAND_HEADING",
}
const GAP: float = 10.0

## The section that lies open.
var current: StringName = &"":
	set(value):
		current = value
		for section: StringName in _tabs:
			_tabs[section].is_open = section == value

var _tabs: Dictionary[StringName, OfficeTab] = {}


func _init() -> void:
	name = &"OfficeTabs"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for section: StringName in SECTIONS:
		var tab := OfficeTab.new()
		tab.name = String(section).capitalize() + "Tab"
		tab.icon_id = ICONS[section]
		tab.name_key = NAMES[section]
		tab.pressed.connect(tab_opened.emit.bind(section))
		add_child(tab)
		_tabs[section] = tab
	resized.connect(_layout)


## The tab of [param section].
func get_tab(section: StringName) -> OfficeTab:
	return _tabs[section]


## The tabs, top to bottom (focus order).
func get_buttons() -> Array[Button]:
	var found: Array[Button] = []
	for section: StringName in SECTIONS:
		found.append(_tabs[section])
	return found


## Counts what waits in each section of [param state].
func show_state(state: GameState) -> void:
	var requests: int = 0
	for column: StringName in [RequestBoardRules.ACCEPTED, RequestBoardRules.IN_PROGRESS]:
		requests += RequestBoardRules.cards(state, column).size()
	_tabs[&"requests"].count = requests
	_tabs[&"personnel"].count = state.recruitment.candidates.size()
	_tabs[&"documents"].count = DeskRules.unread_documents(state)


func _layout() -> void:
	var height: float = (size.y - GAP * (SECTIONS.size() - 1)) / SECTIONS.size()
	for i: int in SECTIONS.size():
		_tabs[SECTIONS[i]].position = Vector2(0, i * (height + GAP))
		_tabs[SECTIONS[i]].size = Vector2(size.x, height)
