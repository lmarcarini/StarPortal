class_name TeamReportScreen
extends Control
## The team report, full screen in the dialogue screen's frame: on the left the team leader's
## own staff portrait on the video link and the name plate (the leader, the team); on the right
## the DebriefSheet (outcome, what it means, the trip, the field days, what came back, the team
## and how each came home), then labelled keys: WORLD REPORT, HOLDING when an object came back,
## and CLOSE. While it shows the clock is held (SimClock hold [constant HOLD]); CLOSE, Esc or
## (B) closes it and releases the hold.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home), issue #478; owner
## request 2026-12-10 (the report must say what the trip did)

## WORLD REPORT was pressed: the location record of [param world_id] was asked for. The screen
## closes first, so the record is not hidden under it and the clock is released.
signal world_requested(world_id: StringName)
## HOLDING was pressed.
signal holding_requested
## The screen closed.
signal closed

## The SimClock hold reason while the report shows.
const HOLD: StringName = &"team_report"
var _simulation: Simulation = null
var _debrief: DebriefRules.Debrief = null
var _holding_clock: bool = false
var _portrait: PortraitWindow = PortraitWindow.new()
var _plate: NamePlate = NamePlate.new()
var _right: VBoxContainer = VBoxContainer.new()
var _sheet: DebriefSheet = DebriefSheet.new()
var _actions: HBoxContainer = HBoxContainer.new()
var _close: BigKey = BigKey.new()


func _init() -> void:
	name = &"TeamReport"
	add_to_group(HallArtefacts.COVER_GROUP)
	visible = false
	z_index = 20
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	add_to_group(Wire.COVER_GROUP)
	var ground: ColorRect = ColorRect.new()
	ground.color = DialogueScreen.GROUND
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ground)
	var body: HBoxContainer = HBoxContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	body.add_theme_constant_override(&"separation", 28)
	add_child(body)
	var left: VBoxContainer = VBoxContainer.new()
	left.add_theme_constant_override(&"separation", 12)
	body.add_child(left)
	_portrait.custom_minimum_size = Vector2(320, 320)
	left.add_child(_portrait)
	left.add_child(_plate)
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_theme_constant_override(&"separation", 22)
	body.add_child(_right)
	_right.add_child(_sheet)
	_actions.name = "Actions"
	_actions.add_theme_constant_override(&"separation", 14)
	_right.add_child(_actions)
	_close.name = "CloseKey"
	_close.text = "HW_KEY_CLOSE"
	_close.set_meta(&"ui_sound", &"back")
	_close.activated.connect(close)


## Reads [param simulation].
func setup(simulation: Simulation) -> void:
	if visible:
		close()
	_simulation = simulation
	_portrait.portrait_defs = simulation.state.portrait_defs


## Shows [param debrief] and holds the clock.
func open(debrief: DebriefRules.Debrief) -> void:
	if _simulation == null or debrief == null:
		return
	_debrief = debrief
	_render()
	show()
	if not _holding_clock:
		_holding_clock = true
		SimClock.hold(HOLD)
	_focus_close.call_deferred()


func _focus_close() -> void:
	if _close.is_visible_in_tree():
		_close.grab_focus()


## WORLD REPORT: closes the screen, then asks for the world's record.
func _ask_for_world() -> void:
	close()
	world_requested.emit(_debrief.world_id)


## Keeps [param debrief] to open later, without showing it.
func keep(debrief: DebriefRules.Debrief) -> void:
	_debrief = debrief


## Closes the screen and releases the clock.
func close() -> void:
	hide()
	if _holding_clock:
		_holding_clock = false
		SimClock.release(HOLD)
	closed.emit()


## The debrief shown last, or null.
func get_debrief() -> DebriefRules.Debrief:
	return _debrief


## The CLOSE key.
func get_close_key() -> BigKey:
	return _close


## The sheet showing the debrief.
func get_sheet() -> DebriefSheet:
	return _sheet


## The key with [param icon] among the action keys, or null.
func get_action(icon: StringName) -> IconKey:
	for key: Node in _actions.find_children("Action_*", "IconKey", true, false):
		if (key as IconKey).icon_id == icon:
			return key as IconKey
	return null


func _render() -> void:
	if _close.get_parent() != null:
		_close.get_parent().remove_child(_close)
	for child: Node in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()
	var state: GameState = _simulation.state
	var speaker: SpeakerDef = state.speaker_defs.get(TeamContactRules.LEADER_SPEAKER)
	var mood: StringName = &"neutral" if _debrief.outcome < 2 else &"wary"
	_portrait.set_channel(&"wormhole", AddressBookText.name_of_world(_debrief.world_id, state))
	_portrait.show_person(_leader(), mood, speaker)
	var leader: PersonState = _leader()
	var title: String = "" if leader == null else DebriefText.role_line(leader.role, true)
	_plate.show_speaker(_debrief.leader, UiPalette.SELECT, title, "")
	_sheet.show_debrief(_debrief, state)
	_fill_actions()


## The leader's roster entry, or null.
func _leader() -> PersonState:
	for person: PersonState in _debrief.people:
		if person.name == _debrief.leader:
			return person
	return null


func _fill_actions() -> void:
	var world: IconKey = _key(&"gate", &"DEBRIEF_KEY_WORLD")
	world.name = "Action_World"
	world.set_help("HW_ICON_GATE")
	world.pressed.connect(_ask_for_world)
	world.visible = not _debrief.world_id.is_empty()
	_actions.add_child(world)
	if _debrief.brought_object:
		var holding: IconKey = _key(&"crate", &"DEBRIEF_KEY_HOLDING")
		holding.name = "Action_Holding"
		holding.set_help("HW_ICON_CRATE")
		holding.pressed.connect(holding_requested.emit)
		_actions.add_child(holding)
	_actions.add_child(_close)


func _key(id: StringName, label: StringName) -> IconKey:
	var key := IconKey.new()
	key.icon_id = id
	key.look = IconKey.Look.STEEL
	key.label = label
	key.label_size = 16
	key.ready.connect(func() -> void: key.custom_minimum_size = Vector2(170, 72))
	key.focus_mode = Control.FOCUS_ALL
	key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return key


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_close) and not _close.get_parent():
		_close.free()


func _exit_tree() -> void:
	if _holding_clock:
		_holding_clock = false
		SimClock.release(HOLD)
