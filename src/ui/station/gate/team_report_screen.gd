class_name TeamReportScreen
extends Control
## The team report, full screen in the dialogue screen's frame: on the left the team leader's
## own staff portrait on the video link, back in the Gate hall, and the name plate
## (the leader, the team); on the right the DebriefSheet (its short screen, or everything behind
## DETAILS), then labelled keys: CLOSE, DETAILS (BACK while they show) and, with the details,
## WORLD REPORT and FINDS when an object came back. A row of what came back closes it and goes to
## that thing. While the team leader is on a call about a find (FindCall) the report waits for the
## call to end. While it shows the clock is held (SimClock hold [constant HOLD]); CLOSE, Esc or (B)
## closes it and releases the hold. From a location with no name yet, it asks for one first
## (NameSlip): every way out stays shut until it has it.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home), issue #478; owner
## requests 2026-12-10 (the report must say what the trip did) and 2026-12-31 (one short screen)

## WORLD REPORT was pressed: the location record of [param world_id] was asked for. The screen
## closes first, so the record is not hidden under it and the clock is released.
signal world_requested(world_id: StringName)
## FINDS was pressed: the finds' screen was asked for. The screen closes first.
signal holding_requested
## A row of what came back was pressed: show [param find] (TripFinds), from [param world_id].
signal find_requested(find: Dictionary, world_id: StringName)
## The screen closed.
signal closed

## The SimClock hold reason while the report shows.
const HOLD: StringName = &"team_report"
## True while the team is still to be seen coming home: the report waits. Set by IncomingWatch.
var held_back: Callable = Callable()

var _simulation: Simulation = null
var _debrief: DebriefRules.Debrief = null
var _holding_clock: bool = false
var _after_call: bool = false
var _after_walk: bool = false
var _portrait: PortraitWindow = PortraitWindow.new()
var _plate: NamePlate = NamePlate.new()
var _right: VBoxContainer = VBoxContainer.new()
var _sheet: DebriefSheet = DebriefSheet.new()
var _slip: NameSlip = NameSlip.new()
var _actions: HBoxContainer = HBoxContainer.new()
var _close: BigKey = BigKey.new()
var _details: IconKey = null
## The keys that show only with the details.
var _more: Array[IconKey] = []


func _init() -> void:
	name = &"TeamReport"
	add_to_group(HallArtefacts.COVER_GROUP)
	visible = false
	z_index = 20
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _enter_tree() -> void:
	EventBus.conversation_ended.connect(_on_conversation_ended)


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
	_right.add_child(_slip)
	_slip.custom_minimum_size.x = DebriefParts.TEXT_WIDTH
	_slip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_slip.leave_changed.connect(_on_leave_changed)
	_slip.named.connect(_close.grab_focus)
	_actions.name = "Actions"
	_actions.add_theme_constant_override(&"separation", 14)
	_right.add_child(_actions)
	_close.name = "CloseKey"
	_close.text = "HW_KEY_CLOSE"
	_close.set_meta(&"ui_sound", &"back")
	_close.activated.connect(_leave)
	_sheet.find_requested.connect(_ask_for_find)


## Reads [param simulation].
func setup(simulation: Simulation) -> void:
	if visible:
		close()
	_simulation = simulation
	_after_call = false
	_after_walk = false
	_portrait.portrait_defs = simulation.state.portrait_defs


## Shows [param debrief] and holds the clock; while the team walks in or a conversation is open,
## once that ends.
func open(debrief: DebriefRules.Debrief) -> void:
	if _simulation == null or debrief == null:
		return
	_debrief = debrief
	_after_walk = held_back.is_valid() and held_back.call() == true
	if _after_walk:
		return
	_after_call = _simulation.state.conversations.active != null
	if _after_call:
		return
	_render()
	show()
	if not _holding_clock:
		_holding_clock = true
		SimClock.hold(HOLD)
	_focus_close.call_deferred()


func _process(_delta: float) -> void:
	if _after_walk and held_back.call() == false:
		open(_debrief)


func _focus_close() -> void:
	if not _close.is_visible_in_tree():
		return
	if _slip.is_asking():
		_slip.get_field().grab_focus()
	else:
		_close.grab_focus()


## Saves the location's name, if one is asked, and closes; false when it still has none.
func _leave() -> bool:
	if not _slip.commit():
		return false
	close()
	return true


func _on_leave_changed(can_leave: bool) -> void:
	_close.disabled = not can_leave
	for key: IconKey in _more:
		key.disabled = not can_leave


## WORLD REPORT: closes the screen, then asks for the world's record.
func _ask_for_world() -> void:
	if _leave():
		world_requested.emit(_debrief.world_id)


## FINDS: closes the screen, then asks for the finds (they open under this screen otherwise).
func _ask_for_finds() -> void:
	if _leave():
		holding_requested.emit()


## A row of what came back: closes the screen, then asks for the thing.
func _ask_for_find(find: Dictionary) -> void:
	if _leave():
		find_requested.emit(find, _debrief.world_id)


func _on_conversation_ended(_uid: int, _cut_off: bool) -> void:
	if _after_call:
		open(_debrief)


## Keeps [param debrief] to open later, without showing it.
func keep(debrief: DebriefRules.Debrief) -> void:
	_debrief = debrief


## Closes the screen and releases the clock.
func close() -> void:
	hide()
	_slip.dismiss()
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


## The slip that asks for the location's name.
func get_name_slip() -> NameSlip:
	return _slip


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
	_more.clear()
	for child: Node in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()
	var state: GameState = _simulation.state
	var speaker: SpeakerDef = state.speaker_defs.get(TeamContactRules.LEADER_SPEAKER)
	var mood: StringName = &"neutral" if _debrief.outcome < 2 else &"wary"
	_portrait.set_channel(&"wormhole", AddressBookText.name_of_world(_debrief.world_id, state))
	var leader: PersonState = _leader()
	_portrait.set_place(state, &"" if leader == null else CallerPlace.HALL)
	_portrait.show_person(leader, mood, speaker)
	var title: String = "" if leader == null else DebriefText.role_line(leader.role, true)
	_plate.show_speaker(_debrief.leader, UiPalette.SELECT, title, "")
	_sheet.show_debrief(_debrief, state)
	_fill_actions()
	# Nobody came home from a lost trip, so nobody has seen the place.
	var is_lost: bool = _debrief.outcome == DebriefRules.Outcome.LOST
	_slip.ask(_simulation, &"" if is_lost else _debrief.world_id)


## The leader's roster entry, or null.
func _leader() -> PersonState:
	for person: PersonState in _debrief.people:
		if person.id == _debrief.leader_id:
			return person
	return null


## DETAILS and BACK: swaps the short screen and the details.
func _toggle_details() -> void:
	_show_details(not _sheet.is_showing_all())


func _show_details(all: bool) -> void:
	_sheet.show_all(all)
	_details.label = &"DEBRIEF_KEY_BACK" if all else &"DEBRIEF_KEY_DETAILS"
	_details.queue_redraw()
	for key: IconKey in _more:
		key.visible = all


func _fill_actions() -> void:
	_actions.add_child(_close)
	_details = _key(&"list", &"DEBRIEF_KEY_DETAILS")
	_details.name = "Action_Details"
	_details.pressed.connect(_toggle_details)
	_actions.add_child(_details)
	var world: IconKey = _key(&"gate", &"DEBRIEF_KEY_WORLD")
	world.name = "Action_World"
	world.set_help("HW_ICON_GATE")
	world.pressed.connect(_ask_for_world)
	if not _debrief.world_id.is_empty():
		_more.append(world)
	_actions.add_child(world)
	if _has_holding():
		var holding: IconKey = _key(&"crate", &"DEBRIEF_KEY_HOLDING")
		holding.name = "Action_Holding"
		holding.set_help("HW_ICON_CRATE")
		holding.pressed.connect(_ask_for_finds)
		_more.append(holding)
		_actions.add_child(holding)
	world.hide()
	_show_details(false)


## True when something from the trip is in Holding (a page saved before finds were kept only
## knows that an object came back).
func _has_holding() -> bool:
	if _debrief.page == null or _debrief.page.brought.is_empty():
		return _debrief.brought_object
	return _debrief.page.brought.any(
		DebriefFinds.is_in_holding.bind(_debrief.world_id, _simulation.state)
	)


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
		_leave()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_close) and not _close.get_parent():
		_close.free()


func _exit_tree() -> void:
	EventBus.conversation_ended.disconnect(_on_conversation_ended)
	if _holding_clock:
		_holding_clock = false
		SimClock.release(HOLD)
