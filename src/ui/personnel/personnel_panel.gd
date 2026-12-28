class_name PersonnelPanel
extends VBoxContainer
## The chosen person's page in the Personnel folder (docs/content/interface-reference.md section
## 10). On top the photo, name, role, skill and pay ([PersonHead]). For a person: where they are,
## with a key to take them off their post, the rooms their role can work in ([RoomChoice]) and
## at the bottom "Send to <room>" for the chosen room, Show on plan and Dismiss (hold, because
## it is destructive). For a candidate: what they are good at, when they leave, their fee, and
## Hire. A red line says why something cannot be done. The panel only emits; the view submits
## the commands.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Emitted when "Send to <room>" is pressed.
signal assign_pressed(person_id: StringName, room_id: StringName)
## Emitted when Unassign is pressed.
signal unassign_pressed(person_id: StringName)
## Emitted when the Dismiss hold confirms.
signal dismiss_held(person_id: StringName)
## Emitted when Hire is pressed.
signal hire_pressed(candidate_id: StringName)
## Show on plan was pressed for [param person_id].
signal show_on_plan_pressed(person_id: StringName)

var _head := PersonHead.new()
var _where: Label = PersonHead.label(RefText.LABEL_MEDIUM, 19)
var _unassign: Button = _key(Button.new(), func() -> void: unassign_pressed.emit(_id))
var _rooms_title: Label = PersonHead.label(RefText.LABEL, 16)
var _scroll := ScrollContainer.new()
var _rooms := VBoxContainer.new()
var _notice: Label = PersonHead.label(RefText.LABEL_MEDIUM, 18)
var _send: Button = _key(Button.new(), func() -> void: assign_pressed.emit(_id, _target))
var _hire: Button = _key(Button.new(), func() -> void: hire_pressed.emit(_id))
var _show_on_plan: Button = _key(Button.new(), func() -> void: show_on_plan_pressed.emit(_id))
var _dismiss: HoldButton = _key(HoldButton.new(), Callable()) as HoldButton
var _id: StringName = &""
var _target: StringName = &""
var _state: GameState = null


func _init() -> void:
	add_theme_constant_override(&"separation", 12)
	_send.theme_type_variation = DeskTheme.AMBER_KEY
	_hire.theme_type_variation = DeskTheme.AMBER_KEY
	_send.clip_text = true
	_dismiss.add_theme_color_override(&"font_color", DeskPaint.INK_RED)
	_dismiss.confirmed.connect(func() -> void: dismiss_held.emit(_id))
	_rooms_title.add_theme_color_override(&"font_color", DeskPaint.INK_DIM)
	_notice.add_theme_color_override(&"font_color", DeskPaint.INK_RED)
	_where.size_flags_horizontal = SIZE_EXPAND_FILL
	_where.size_flags_vertical = SIZE_SHRINK_CENTER
	_unassign.size_flags_vertical = SIZE_SHRINK_CENTER
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_rooms.size_flags_horizontal = SIZE_EXPAND_FILL
	_rooms.add_theme_constant_override(&"separation", 0)
	_scroll.add_child(_rooms)
	for part: Control in [_head, RecordFolderLook.rule(), _line([_where, _unassign])]:
		add_child(part)
	for part: Control in [_rooms_title, _scroll, _notice, _send, _hire]:
		add_child(part)
	add_child(_line([_show_on_plan, _dismiss]))
	for key: Button in [_show_on_plan, _dismiss]:
		key.size_flags_horizontal = SIZE_EXPAND_FILL


## Shows the person or candidate [param id] as it stands in [param state]; an unknown id leaves
## the page blank.
func show_id(state: GameState, id: StringName) -> void:
	_state = state
	var person: PersonState = state.staff.find_person(id)
	var candidate: CandidateState = state.recruitment.find_candidate(id)
	if id != _id:
		_target = &""
	_id = id if person != null or candidate != null else &""
	_notice.text = ""
	visible = not _id.is_empty()
	_unassign.visible = person != null and person.is_assigned()
	_rooms_title.visible = person != null
	_dismiss.visible = person != null
	_hire.visible = candidate != null
	if person != null:
		_show_person(person)
	else:
		_show_rooms([], null)
		_show_on_plan.visible = false
	if candidate != null:
		_show_candidate(candidate)
	elif person == null:
		_head.show_face(&"", {})


## Shows [param text] over the keys (a refusal or a result).
func show_notice(text: String) -> void:
	_notice.text = text


## The line [method show_notice] writes.
func get_notice() -> String:
	return _notice.text


## Returns the page's lines, top to bottom: name, role, pay, where.
func lines() -> Array[String]:
	return [_head.name_label.text, _head.role_label.text, _head.pay_label.text, _where.text]


## Returns the "Send to <room>" key.
func get_send_button() -> Button:
	return _send


## Returns the Unassign key.
func get_unassign_button() -> Button:
	return _unassign


## Returns the rooms listed.
func room_choices() -> Array[RoomChoice]:
	var found: Array[RoomChoice] = []
	for child: Node in _rooms.get_children():
		found.append(child as RoomChoice)
	return found


## Returns the photo beside the name.
func get_portrait() -> StaffPortrait:
	return _head.portrait


## Returns the Hire button.
func get_hire_button() -> Button:
	return _hire


## Returns the Dismiss hold button.
func get_dismiss_button() -> HoldButton:
	return _dismiss


## Returns the id shown, or &"".
func get_id() -> StringName:
	return _id


## The key for the page's main action, or null when it has none now.
func main_key() -> Button:
	for key: Button in [_send, _hire]:
		if key.visible and not key.disabled:
			return key
	return null


func _show_person(person: PersonState) -> void:
	_head.write_person(person)
	_where.text = PersonnelText.where(_state, person)
	_unassign.text = tr(&"STAFF_UNASSIGN")
	_dismiss.text = tr(&"STAFF_DISMISS")
	_show_on_plan.text = tr(&"STAFF_SHOW_ON_PLAN")
	_rooms_title.text = tr(&"STAFF_CAN_WORK_IN")
	var away: bool = StaffRules.is_on_team(_state, person.id)
	var on_base: bool = person.is_on_base(_state.clock.tick)
	_show_on_plan.visible = on_base and not away
	var rooms: Array[RoomState] = StaffPicks.work_rooms(_state, person)
	_show_rooms(rooms, person)
	if not on_base:
		_notice.text = tr(&"STAFF_ERR_NOT_ON_BASE")
	elif away:
		_notice.text = tr(&"STAFF_ERR_ON_EXPEDITION")
	elif rooms.is_empty() and not person.is_assigned():
		_notice.text = tr(&"STAFF_NO_ROOM_FOR_ROLE")
	elif _target.is_empty() and not person.is_assigned():
		_notice.text = tr(&"STAFF_NO_ROOM")


## Lists [param rooms] for [param person]; the first with a free post is chosen until another is.
func _show_rooms(rooms: Array[RoomState], person: PersonState) -> void:
	var open: Array[StringName] = []
	if person != null:
		for room: RoomState in StaffPicks.rooms_for(_state, person):
			open.append(room.id)
	if not open.has(_target):
		_target = &"" if open.is_empty() else open[0]
	while _rooms.get_child_count() > rooms.size():
		var last: Node = _rooms.get_child(-1)
		_rooms.remove_child(last)
		last.queue_free()
	while _rooms.get_child_count() < rooms.size():
		var choice := RoomChoice.new()
		choice.pressed.connect(func() -> void: _choose(choice.room_id))
		_rooms.add_child(choice)
	for i: int in rooms.size():
		room_choices()[i].show_room(_state, rooms[i], person, rooms[i].id == _target)
	_rooms_title.visible = not rooms.is_empty()
	_send.visible = not _target.is_empty()
	if _send.visible:
		var words: String = PersonnelText.room_word(_state, _state.base.find_room(_target))
		_send.text = tr(&"STAFF_SEND_TO").format({"room": words})


func _choose(room_id: StringName) -> void:
	_target = room_id
	if _state != null:
		show_id(_state, _id)


func _show_candidate(candidate: CandidateState) -> void:
	_head.write_candidate(candidate)
	_where.text = (
		"%s\n%s" % [PersonnelText.leaves(_state, candidate), PersonnelText.offer(candidate)]
	)
	var fee: String = MoneyLabel.format_k(RecruitmentRules.fee_k(candidate))
	_hire.text = tr(&"STAFF_HIRE").format({"fee": fee})
	var error: StringName = RecruitmentRules.hire_error(_state, candidate.id)
	_hire.disabled = not error.is_empty()
	if not error.is_empty():
		_notice.text = PersonnelText.refusal(error)


static func _key(button: Button, action: Callable) -> Button:
	button.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	button.focus_mode = FOCUS_ALL
	if action.is_valid():
		button.pressed.connect(action)
	return button


static func _line(parts: Array[Control]) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 12)
	for part: Control in parts:
		line.add_child(part)
	return line
