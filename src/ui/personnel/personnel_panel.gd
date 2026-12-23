class_name PersonnelPanel
extends VBoxContainer
## The chosen person's file in the Personnel folder (docs/content/m26-staff-and-money.md
## section 6). The portrait (docs/content/portraits.md, M8-02) is a photo clipped above the
## name at 2:1.
## For a person: name, role, skill and salary, room or arrival, then Assign…, Unassign and
## Dismiss (hold, because it is destructive). For a candidate: name, role, skill and salary,
## pipeline, fee and arrival time, then Hire. Assign… swaps the buttons for the rooms with a
## free slot of the person's role, each with its effect, and Back. A button greyed by a
## refusal shows why under it. The panel only emits; the view submits the commands.
## Bible: docs/content/m26-staff-and-money.md section 6

## Emitted when a room is picked on the Assign… list.
signal assign_pressed(person_id: StringName, room_id: StringName)
## Emitted when Unassign is pressed.
signal unassign_pressed(person_id: StringName)
## Emitted when the Dismiss hold confirms.
signal dismiss_held(person_id: StringName)
## Emitted when Hire is pressed.
signal hire_pressed(candidate_id: StringName)
## Show on plan was pressed for [param person_id].
signal show_on_plan_pressed(person_id: StringName)

## White mat round the photo, in pixels.
const _MAT: float = 6.0

var _heading: Label = _add_label(RefText.LABEL, 15, DeskPaint.INK_DIM)
var _portrait: StaffPortrait = _add_portrait()
var _name: Label = _add_label(RefText.LABEL, 28, DeskPaint.INK)
var _role: Label = _add_label(RefText.LABEL, 17, DeskPaint.INK_DIM)
var _skill: Label = _add_label(RefText.MONO, 15, DeskPaint.INK)
var _where: Label = _add_label(RefText.LABEL_MEDIUM, 17, DeskPaint.INK)
var _assign: Button = _add_button(Button.new(), _open_rooms)
var _unassign: Button = _add_button(Button.new(), _on_unassign)
var _dismiss: HoldButton = _add_button(HoldButton.new(), Callable()) as HoldButton
var _hire: Button = _add_button(Button.new(), _on_hire)
var _show_on_plan: Button = _add_button(Button.new(), _on_show_on_plan)
var _rooms: VBoxContainer = VBoxContainer.new()
var _notice: Label = _add_label(RefText.MONO, 14, DeskPaint.INK_RED)
var _id: StringName = &""
var _state: GameState = null


func _init() -> void:
	add_theme_constant_override(&"separation", 8)
	_rooms.add_theme_constant_override(&"separation", 8)
	_assign.theme_type_variation = DeskTheme.AMBER_KEY
	_hire.theme_type_variation = DeskTheme.AMBER_KEY
	_pad(_heading, 0, 10)
	_pad(_name, 10, 0)
	sort_children.connect(queue_redraw)
	_dismiss.confirmed.connect(func() -> void: dismiss_held.emit(_id))
	add_child(_rooms)
	move_child(_notice, -1)


## Shows the person or candidate [param id] as it stands in [param state]; an unknown id
## shows only the heading. Closes the Assign… list.
func show_id(state: GameState, id: StringName) -> void:
	_state = state
	_id = id
	_heading.text = tr(&"STAFF_SELECTED")
	_close_rooms()
	for label: Label in [_name, _role, _skill, _where]:
		label.text = ""
	for button: Button in buttons():
		button.visible = false
	_show_on_plan.visible = false
	var person: PersonState = state.staff.find_person(id)
	var candidate: CandidateState = state.recruitment.find_candidate(id)
	_portrait.show_record(&"", {})
	_portrait.visible = false
	if person != null:
		_show_portrait(person.id, person.appearance)
		_show_person(person)
	elif candidate != null:
		_show_portrait(candidate.id, candidate.appearance)
		_show_candidate(candidate)
	else:
		_id = &""


## Shows [param text] under the buttons (a refusal or a result).
func show_notice(text: String) -> void:
	_notice.text = text


## Returns the panel's lines, top to bottom: heading, name, role, skill, where, notice.
func lines() -> Array[String]:
	return [_heading.text, _name.text, _role.text, _skill.text, _where.text, _notice.text]


## Returns the buttons: Assign…, Unassign, Dismiss, Hire.
func buttons() -> Array[Button]:
	return [_assign, _unassign, _dismiss, _hire]


## Returns the buttons of the open Assign… list (rooms, then Back), or none.
func room_buttons() -> Array[Button]:
	var found: Array[Button] = []
	for child: Node in _rooms.get_children():
		if child is Button and not child.is_queued_for_deletion():
			found.append(child as Button)
	return found


## Returns the portrait shown above the name.
func get_portrait() -> StaffPortrait:
	return _portrait


## Returns the Hire button.
func get_hire_button() -> Button:
	return _hire


## Returns the Dismiss hold button.
func get_dismiss_button() -> HoldButton:
	return _dismiss


## Returns the id shown, or &"".
func get_id() -> StringName:
	return _id


## True while the Assign… list is open.
func is_picking() -> bool:
	return _rooms.visible


## Opens the Assign… list for the person shown and focuses its first entry.
func open_rooms() -> void:
	_open_rooms()


func _show_person(person: PersonState) -> void:
	_fill(person.name, person.role, person.skill, person.salary_k)
	_where.text = PersonnelText.where(_state, person)
	_assign.text = tr(&"STAFF_ASSIGN")
	_unassign.text = tr(&"STAFF_UNASSIGN")
	_dismiss.text = tr(&"STAFF_DISMISS")
	var on_base: bool = person.is_on_base(_state.clock.tick)
	_assign.visible = true
	_assign.disabled = not on_base or StaffPicks.rooms_for(_state, person).is_empty()
	_unassign.visible = person.is_assigned()
	_dismiss.visible = true
	_show_on_plan.text = tr(&"STAFF_SHOW_ON_PLAN")
	_show_on_plan.visible = on_base and not StaffRules.is_on_team(_state, person.id)
	if not on_base:
		_notice.text = tr(&"STAFF_ERR_NOT_ON_BASE")
	elif _assign.disabled:
		_notice.text = tr(&"STAFF_NO_ROOM")


func _show_candidate(candidate: CandidateState) -> void:
	_fill(candidate.name, candidate.role, candidate.skill, candidate.salary_k)
	_where.text = PersonnelText.candidate_line(_state, candidate)
	_hire.text = tr(&"STAFF_HIRE").format(
		{"fee": MoneyLabel.format_k(RecruitmentRules.fee_k(candidate))}
	)
	_hire.visible = true
	var error: StringName = RecruitmentRules.hire_error(_state, candidate.id)
	_hire.disabled = not error.is_empty()
	if not error.is_empty():
		_notice.text = PersonnelText.refusal(error)


func _fill(name: String, role: StringName, skill: int, salary_k: int) -> void:
	_notice.text = ""
	_name.text = name
	_role.text = PersonnelText.role_name(role)
	_skill.text = (
		"%s  %s  %s"
		% [PersonnelText.stars(skill), PersonnelText.skill(skill), PersonnelText.salary(salary_k)]
	)


func _open_rooms() -> void:
	var person: PersonState = null if _state == null else _state.staff.find_person(_id)
	if person == null:
		return
	_close_rooms()
	for room: RoomState in StaffPicks.rooms_for(_state, person):
		var room_id: StringName = room.id
		var text: String = PersonnelText.room_option(_state, room, person)
		_rooms.add_child(_make_button(text, func() -> void: assign_pressed.emit(_id, room_id)))
	_rooms.add_child(_make_button(tr(&"STAFF_BACK"), _back))
	for button: Button in buttons():
		button.visible = false
	_show_on_plan.visible = false
	_rooms.visible = true
	room_buttons()[0].grab_focus()


func _back() -> void:
	if _state != null:
		show_id(_state, _id)
	_assign.grab_focus()


func _close_rooms() -> void:
	for child: Node in _rooms.get_children():
		_rooms.remove_child(child)
		child.queue_free()
	_rooms.visible = false


func _on_unassign() -> void:
	unassign_pressed.emit(_id)


func _on_hire() -> void:
	hire_pressed.emit(_id)


func _add_button(button: Button, action: Callable) -> Button:
	button.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	button.focus_mode = FOCUS_ALL
	button.visible = false
	if action.is_valid():
		button.pressed.connect(action)
	add_child(button)
	return button


func _make_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	button.focus_mode = FOCUS_ALL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.text = text
	button.pressed.connect(action)
	return button


func _show_portrait(id: StringName, record: Dictionary) -> void:
	_portrait.show_record(id, record)
	_portrait.visible = not record.is_empty()
	queue_redraw()


func _add_portrait() -> StaffPortrait:
	var portrait := StaffPortrait.new()
	portrait.set_portrait_scale(2)
	portrait.visible = false
	add_child(portrait)
	return portrait


## Room above and below [param label], for the photo's mat and clip.
func _pad(label: Label, top: float, bottom: float) -> void:
	var box := StyleBoxEmpty.new()
	box.content_margin_top = top
	box.content_margin_bottom = bottom
	label.add_theme_stylebox_override(&"normal", box)


## The photo's mat, its shadow and the clip that holds it on the page.
func _draw() -> void:
	if not _portrait.visible:
		return
	var mat := Rect2(_portrait.position, _portrait.size).grow(_MAT)
	DeskPaint.shadow(self, mat)
	draw_rect(mat, Color8(244, 242, 234))
	draw_rect(
		Rect2(mat.get_center().x - 6, mat.position.y - 12, 12, 18),
		Color8(130, 132, 128),
		false,
		2.0
	)


func _add_label(face: Font, font_size: int, ink: Color) -> Label:
	var label := Label.new()
	label.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override(&"font", face)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", ink)
	add_child(label)
	return label


func _on_show_on_plan() -> void:
	show_on_plan_pressed.emit(_id)
