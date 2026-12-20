class_name SendRail
extends HBoxContainer
## The send rail on the floor right of the ramp while a wormhole is open
## (interface-reference.md section 5, send_rail): DRONE, TEAM and HAIL as
## 96 x 100 keys 10 px apart, icon over label, badges as paper discs; used keys are off, the
## key whose sheet is open is lit (states and hover reasons from [SendRailRules]); a small
## STAND BY key after them while the gate operates. Once a team is out TEAM becomes HAIL TEAM
## (M9-06). A press operates the gate first if it is standing by, then submits the key's
## command; a refusal becomes the key's hover reason. Keys 1 to 3 press them.
## Bible: docs/content/interface-rethink.md section 4 (Gate, With a wormhole open)

## Key [param id]'s command was accepted.
signal key_used(id: StringName)
## TEAM was pressed while a team can be sent (the mission sheet opens on it, M4.9-10).
signal team_requested

## Actions that press keys 1 to 5.
const RAIL_ACTIONS: Array[StringName] = [
	&"dialog_choice_1",
	&"dialog_choice_2",
	&"dialog_choice_3",
	&"dialog_choice_4",
	&"station_rail_5"
]

## Key size, in pixels.
const CAP_SIZE: Vector2 = Vector2(96, 100)

## When set, TEAM emits team_requested instead of sending at once.
var team_opens_sheet: bool = false
## When cleared, the STAND BY key never shows (the portal view, where time stands still).
var shows_stand_by: bool = true
## When set the rail draws nothing (the portal console stands in for it) but still presses its keys
## and takes the keys 1 to 3 while its parent shows.
var headless: bool = false
## When cleared the rail never takes the keys 1 to 5 (the station's own rail, which never shows:
## the portal view carries the keys).
var takes_keys: bool = true

var _simulation: Simulation = null
var _keys: Dictionary[StringName, IconKey] = {}
var _stand_by: IconKey = IconKey.new()


func _ready() -> void:
	add_theme_constant_override(&"separation", 10)
	for id: StringName in SendRailRules.KEYS:
		var key: IconKey = IconKey.new()
		key.name = "Rail" + String(id).capitalize()
		key.icon_id = id
		key.look = IconKey.Look.STEEL
		if id == &"team":
			key.set_meta(&"ui_sound", &"select")
		key.label = "STATION_RAIL_" + String(id).to_upper()
		key.pressed.connect(press.bind(id))
		_keys[id] = key
		add_child(key)
	_stand_by.name = "StandBy"
	_stand_by.icon_id = &"clock"
	_stand_by.set_help("STATION_STAND_BY")
	_stand_by.pressed.connect(stand_by)
	add_child(_stand_by)
	_stand_by.look = IconKey.Look.STEEL
	_stand_by.custom_minimum_size = Vector2(44, 44)
	_stand_by.size_flags_vertical = Control.SIZE_SHRINK_END
	for key: IconKey in _keys.values():
		key.custom_minimum_size = CAP_SIZE


## Reads [param simulation].
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	refresh()


## Shows the rail for the state now (hidden while no wormhole is open).
func refresh() -> void:
	if _simulation == null:
		return
	var state: GameState = _simulation.state
	var shown: bool = SendRailRules.is_shown(state)
	visible = shown and not headless
	if not shown:
		return
	for look: SendRailRules.KeyLook in SendRailRules.looks(state):
		var key: IconKey = _keys[look.id]
		key.visible = look.shown
		key.set_state(look.state as IconKey.KeyState)
		key.badge_text = look.badge
		key.icon_id = look.icon if not look.icon.is_empty() else look.id
		var own_label: String = "STATION_RAIL_" + String(look.id).to_upper()
		key.label = look.label if not look.label.is_empty() else own_label
		key.queue_redraw()
		key.set_help(String(look.reason))
	_stand_by.visible = (
		shows_stand_by and state.gate.operating and not state.gate.is_incoming_lock()
	)


## Presses key [param id].
func press(id: StringName) -> void:
	if (
		_simulation == null
		or not SendRailRules.is_shown(_simulation.state)
		or not _keys[id].visible
	):
		return
	var state: GameState = _simulation.state
	if id == &"team" and team_opens_sheet and not SendRailRules.team_is_hail(state):
		team_requested.emit()
		return
	var command: Command = SendRailRules.command_for(state, id)
	if command == null:
		return
	if not state.gate.operating and not state.gate.is_incoming_lock():
		_simulation.submit(OperateGateCommand.new())
	var result: CommandResult = _simulation.submit(command)
	refresh()
	if not result.is_ok:
		_keys[id].set_help(String(SendRailRules.reason_key(result.error_code)))
		return
	key_used.emit(id)


## Stands by: the wormhole stays open, the gate stops slowing the clock.
func stand_by() -> void:
	if _simulation != null and _simulation.state.gate.operating:
		_simulation.submit(StandByCommand.new())
	refresh()


## The key for [param id].
func get_key(id: StringName) -> IconKey:
	return _keys[id]


func _process(_delta: float) -> void:
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not takes_keys:
		return
	var holder: CanvasItem = get_parent() as CanvasItem
	var live: bool = headless and holder != null and holder.is_visible_in_tree()
	if not (is_visible_in_tree() or live):
		return
	for index: int in mini(RAIL_ACTIONS.size(), SendRailRules.KEYS.size()):
		if event.is_action_pressed(RAIL_ACTIONS[index]):
			press(SendRailRules.KEYS[index])
			get_viewport().set_input_as_handled()
			return
