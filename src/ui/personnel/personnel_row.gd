class_name PersonnelRow
extends PanelContainer
## One line of the Personnel folder's list (docs/content/interface-reference.md section 10): an
## edge in the role's colour, the face from the portrait at 1:1 (docs/content/portraits.md,
## M8-02), the name, the role, the skill as diamonds, then for a person their post and for a
## candidate the days until they leave, and the pay per 30 days. The diamonds' hover gives the
## skill as a number. The row takes focus (D-pad, click); focusing it emits [signal chosen], and
## (A) or Enter on it emits [signal activated].
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Emitted when the row takes focus.
signal chosen(id: StringName)
## Emitted on (A) or Enter while the row has focus.
signal activated(id: StringName)

## Height of a row, in pixels.
const HEIGHT: int = 57
## Widths of the role, place and pay columns; the name takes the rest.
const WIDTHS: Array[int] = [104, 206, 58]
## Width of the edge in the role's colour.
const _EDGE: float = 6.0

var id: StringName = &""
## True while this row's file is open beside the list.
var selected: bool = false:
	set(value):
		selected = value
		queue_redraw()
var _role_color: Color = CandidateLook.OTHER
var _name: Label = _label(RefText.LABEL, 21, 0)
var _role: Label = _label(RefText.LABEL_MEDIUM, 18, WIDTHS[0])
var _skill: SkillRow = SkillRow.make(8.0)
var _place: Label = _label(RefText.LABEL_MEDIUM, 18, WIDTHS[1])
var _pay: Label = _label(RefText.MONO, 17, WIDTHS[2])
var _portrait := StaffPortrait.new()


func _init() -> void:
	custom_minimum_size.y = HEIGHT
	focus_mode = FOCUS_ALL
	mouse_filter = MOUSE_FILTER_STOP
	var padding := StyleBoxEmpty.new()
	padding.content_margin_left = _EDGE
	padding.content_margin_right = 12.0
	add_theme_stylebox_override(&"panel", padding)
	var box := HBoxContainer.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 14)
	_name.size_flags_horizontal = SIZE_EXPAND_FILL
	_pay.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_portrait.crop = StaffPortrait.FACE
	for part: Control in [_portrait, _name, _role, _skill, _place, _pay]:
		box.add_child(part)
	add_child(box)
	focus_entered.connect(_on_focus)
	for event: Signal in [focus_exited, mouse_entered, mouse_exited]:
		event.connect(queue_redraw)


## Shows [param person] as it stands in [param state].
func show_person(state: GameState, person: PersonState) -> void:
	id = person.id
	_fill(person.name, person.role, person.skill, person.salary_k)
	_portrait.show_record(person.id, person.appearance)
	_place.text = PersonnelText.place_short(state, person)
	var is_red: bool = (
		PersonnelText.has_no_post(state, person) or TeamHealth.shows_injury(state, person)
	)
	_place.add_theme_color_override(&"font_color", DeskPaint.INK_RED if is_red else DeskPaint.INK)
	tooltip_text = PersonnelText.where(state, person)
	_add_lean_tooltip(person.lean)
	modulate = Color(1, 1, 1, 0.6) if not person.is_on_base(state.clock.tick) else Color.WHITE


## Shows [param candidate] as it stands in [param state] ("Leaves in 5 d").
func show_candidate(state: GameState, candidate: CandidateState) -> void:
	id = candidate.id
	_fill(candidate.name, candidate.role, candidate.skill, candidate.salary_k)
	_portrait.show_record(candidate.id, candidate.appearance)
	_place.text = PersonnelText.leaves(state, candidate)
	_place.add_theme_color_override(&"font_color", DeskPaint.INK)
	tooltip_text = ""
	_add_lean_tooltip(candidate.lean)
	modulate = Color.WHITE


## Returns the row's labels, left to right: name, role, place, pay.
func labels() -> Array[Label]:
	return [_name, _role, _place, _pay]


## Returns the row's diamonds.
func get_skill() -> SkillRow:
	return _skill


## Returns the row's portrait (the face window).
func get_portrait() -> StaffPortrait:
	return _portrait


## Returns the row's texts, left to right.
func texts() -> Array[String]:
	var found: Array[String] = []
	for label: Label in labels():
		found.append(label.text)
	return found


func _fill(name: String, role: StringName, skill: int, salary_k: int) -> void:
	_name.text = name
	_role.text = PersonnelText.role_name(role)
	_role.add_theme_color_override(&"font_color", CandidateLook.ink_of(role))
	_role_color = CandidateLook.color_of(role)
	queue_redraw()
	_skill.skill = skill
	_skill.tooltip_text = PersonnelText.skill(skill)
	_pay.text = MoneyLabel.format_k(salary_k)


## Adds the lean's effect ("Base: +1 skill in their room") under the diamonds' "Skill 3" hover.
func _add_lean_tooltip(lean: StringName) -> void:
	var hint: String = PersonnelText.lean_hint(lean)
	if not hint.is_empty():
		_skill.tooltip_text += "\n" + hint


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		accept_event()
	elif event.is_action_pressed(&"ui_accept"):
		accept_event()
		activated.emit(id)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if selected:
		draw_rect(rect, Color(RefPaint.AMBER, 0.28))
	elif get_global_rect().has_point(get_global_mouse_position()):
		draw_rect(rect, Color(DeskPaint.INK, 0.06))
	draw_rect(Rect2(0, 0, _EDGE, size.y - 1), _role_color)
	draw_line(Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), Color(DeskPaint.INK, 0.2), 1.0)
	if has_focus(true):
		draw_rect(rect.grow(-1.0), DeskPaint.INK, false, 2.0)


func _on_focus() -> void:
	queue_redraw()
	chosen.emit(id)


static func _label(face: Font, font_size: int, width: int) -> Label:
	var label := Label.new()
	label.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	label.custom_minimum_size.x = width
	label.size_flags_vertical = SIZE_SHRINK_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_override(&"font", face)
	label.add_theme_font_size_override(&"font_size", font_size)
	return label
