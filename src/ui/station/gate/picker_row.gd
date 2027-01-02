class_name PickerRow
extends Button
## One person in the person picker (M18-06): the face, the name, the profession and the skill as
## dots, and FREE, ON TEAM or the room they work in. Dimmed and disabled when they cannot be
## picked: for a room, those on a team. Draws itself on paper.
## Bible: docs/content/m18-simple-record.md section 6

const _FACE: float = 44.0
const _DOT: float = 4.0

var _person: PersonState = null
var _status: String = ""
## The status without the level, for a line too short for all of it.
var _short_status: String = ""
var _skill: int = 0
## What they would give the room they are picked for ("+20%"), or "".
var _share: String = ""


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
	_share = ""
	disabled = false
	var room: RoomState = state.base.find_room(person.room_id)
	if room != null and not on_team:
		_status = PersonnelText.room_name(state, room).to_upper()
		_short_status = _room_only(state, room)
	else:
		_status = tr(&"PICKER_ON_TEAM" if on_team else &"PICKER_FREE")
		_short_status = _status
	_finish()


## Shows [param person] of [param state] as someone to put in a room (RoomStaffPicker): their
## skill at base work and, in the Control Room, what they would give [param target]; someone in
## another room can be picked, someone on a team cannot.
func show_for_room(state: GameState, person: PersonState, target: RoomState) -> void:
	_share = ControlRoomText.share(state, target, person)
	_person = person
	_skill = LeanRules.room_skill(person)
	disabled = StaffRules.is_on_team(state, person.id)
	var room: RoomState = state.base.find_room(person.room_id)
	if disabled or room == null:
		_status = tr(&"PICKER_ON_TEAM" if disabled else &"PICKER_FREE")
		_short_status = _status
	else:
		_status = PersonnelText.room_name(state, room).to_upper()
		_short_status = _room_only(state, room)
	_finish()


## The hover text and a redraw, once the person and the status are set.
func _finish() -> void:
	var person: PersonState = _person
	tooltip_text = "%s · %s" % [person.name, PersonnelText.role_name(person.role)]
	if _status != tr(&"PICKER_FREE"):
		tooltip_text += " · " + _status
	queue_redraw()


## The status shown: FREE, ON TEAM, or the room.
func get_status() -> String:
	return _status


## What they would give the room, as shown ("+20%"); "" when nothing is shown.
func get_share() -> String:
	return _share


## The status as drawn in the space the person's name leaves on their line: without the level
## when that is short, and cut if it must be. The full room is in the hover text.
func get_status_line() -> String:
	if RefText.make(RefText.LABEL, 13, RefPaint.INK, 1.0).width(_status) <= _status_room():
		return _status
	return RefFit.clipped(_status_style(RefPaint.INK, _short_status), _short_status, _status_room())


## Pixels between the end of the name and the row's right margin.
func _status_room() -> float:
	var name_end: float = _FACE + 14.0 + _name_style(RefPaint.INK).width(_person.name)
	return size.x - 6.0 - name_end - 10.0


static func _name_style(ink: Color) -> RefText:
	return RefText.make(RefText.LABEL, 17, ink, 1.0)


func _status_style(ink: Color, line: String) -> RefText:
	return RefFit.shrunk(RefText.make(RefText.LABEL, 13, ink, 1.0), line, _status_room(), 11)


static func _room_only(state: GameState, room: RoomState) -> String:
	var def: RoomDef = null if room == null else state.room_defs.get(room.def_id)
	return "" if def == null else String(TranslationServer.translate(def.name_key)).to_upper()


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
	_name_style(ink).draw(self, Vector2(left, 6), _person.name)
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
	_status_style(status_ink, get_status_line()).draw(
		self, Vector2(size.x - 6, 6), get_status_line(), "ra"
	)
	RefText.make(RefText.LABEL, 15, ink, 1.0).draw(self, Vector2(size.x - 6, 27), _share, "ra")
	draw_line(Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), Color(RefPaint.INK, 0.2))
