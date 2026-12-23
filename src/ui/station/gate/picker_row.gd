class_name PickerRow
extends Button
## One person in the person picker (M18-06): the face, the name, the profession and the skill as
## dots, and FREE, ON TEAM or the room they work in (dimmed and disabled). Draws itself on paper.
## Bible: docs/content/m18-simple-record.md section 6

const _FACE: float = 44.0
const _DOT: float = 4.0

var _person: PersonState = null
var _status: String = ""
var _skill: int = 0


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	RefKeyLook.clear_boxes(self)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## Shows [param person] of [param state]; [param on_team] when already picked.
func show_person(state: GameState, person: PersonState, on_team: bool) -> void:
	_person = person
	_skill = FieldCheck.skill_of(person)
	var error: StringName = ExpeditionRules.person_error(state, person.id)
	disabled = error == ExpeditionRules.WORKS_IN_ROOM
	if disabled:
		var room: String = PersonnelText.room_name(state, state.base.find_room(person.room_id))
		_status = room.to_upper()
	else:
		_status = tr(&"PICKER_ON_TEAM" if on_team else &"PICKER_FREE")
	tooltip_text = "%s · %s" % [person.name, PersonnelText.role_name(person.role)]
	queue_redraw()


## The status shown: FREE, ON TEAM, or the room.
func get_status() -> String:
	return _status


## The person shown.
func get_person() -> PersonState:
	return _person


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if (is_hovered() or has_focus(true)) and not disabled:
		draw_rect(rect, Color(RefPaint.AMBER, 0.18))
	var alpha: float = 0.45 if disabled else 1.0
	var ink := Color(RefPaint.INK, alpha)
	var face := Rect2(Vector2(4, (size.y - _FACE) * 0.5), Vector2(_FACE, _FACE))
	FaceTile.draw_face(self, face, _person)
	if disabled:
		draw_rect(face, Color(RefPaint.PAPER, 0.5))
	var left: float = face.end.x + 10.0
	RefText.make(RefText.LABEL, 17, ink, 1.0).draw(self, Vector2(left, 6), _person.name)
	var role: String = PersonnelText.role_name(_person.role).to_upper()
	RefText.make(RefText.LABEL_MEDIUM, 13, Color(DeskPaint.INK_DIM, alpha), 1.0).draw(
		self, Vector2(left, 28), role
	)
	for dot: int in 5:
		var centre := Vector2(left + 100 + dot * (_DOT * 2 + 3), 36)
		if dot < _skill:
			draw_circle(centre, _DOT, ink)
		else:
			draw_arc(centre, _DOT, 0, TAU, 12, ink, 1.0)
	var status_ink: Color = DeskPaint.INK_GREEN if _status == tr(&"PICKER_FREE") else ink
	RefText.make(RefText.LABEL, 13, status_ink, 1.0).draw(
		self, Vector2(size.x - 6, 6), _status, "ra"
	)
	draw_line(Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), Color(RefPaint.INK, 0.2))
