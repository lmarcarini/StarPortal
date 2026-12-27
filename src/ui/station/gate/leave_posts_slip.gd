class_name LeavePostsSlip
extends Control
## The slip beside the mission sheet's GO key (owner, 2026-12-27): when the team has people who
## work in rooms, the first GO shows who leaves which room, and a second GO sends them. They stay
## without a post when they come home. Reads state only.
## Bible: docs/content/m9-expeditions-first.md section 5

const WIDTH: float = 260.0
const _PAD: float = 14.0

var _label: Label = Label.new()


func _init() -> void:
	name = &"LeavePosts"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.position = Vector2(_PAD, _PAD)
	_label.size.x = WIDTH - _PAD * 2.0
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_color_override(&"font_color", LoadoutPanel.RED)
	_label.add_theme_font_size_override(&"font_size", 16)
	add_child(_label)
	hide()


## Shows who of [param people] leaves a post in [param state], its foot level with the
## sheet's; hides and returns false when nobody does.
func warn(state: GameState, people: Array[StringName]) -> bool:
	var leaving: Array[PersonState] = []
	if not people.is_empty():
		leaving = ExpeditionRules.people_at_posts(state, people)
	visible = not leaving.is_empty()
	if not visible:
		return false
	_label.text = text_for(state, leaving)
	_label.size.y = 0.0
	size = Vector2(WIDTH, _label.get_minimum_size().y + _PAD * 2.0)
	position = Vector2(-6.0, MissionSheet.SIZE.y) - size
	queue_redraw()
	return true


## The warning shown.
func get_text() -> String:
	return _label.text


## The warning for [param leaving]: a line per person with their room, then what GO does.
static func text_for(state: GameState, leaving: Array[PersonState]) -> String:
	var lines: PackedStringArray = [TranslationServer.translate(&"LEAVE_POSTS_HEAD")]
	for person: PersonState in leaving:
		var room: RoomState = state.base.find_room(person.room_id)
		lines.append("%s · %s" % [person.name, PersonnelText.room_name(state, room)])
	lines.append(TranslationServer.translate(&"LEAVE_POSTS_FOOT"))
	return "\n".join(lines)


func _draw() -> void:
	RefPaint.paper(self, Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0))
