class_name RoomChoice
extends Button
## One room a person could work in, on their page in the Personnel folder: its name, how many of
## its posts are taken, and what they would add there. The chosen one is marked; a full room is
## faint and cannot be chosen.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

const HEIGHT: float = 60.0
const _PAD: float = 10.0

var room_id: StringName = &""
## The room's name, its posts and the line under them, as shown.
var words: PackedStringArray = ["", "", ""]


func _init() -> void:
	custom_minimum_size.y = HEIGHT
	size_flags_horizontal = SIZE_EXPAND_FILL
	toggle_mode = true
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())
	add_theme_stylebox_override(&"hover_pressed", StyleBoxEmpty.new())


## Shows [param room] of [param state] as a place for [param person]; [param chosen] marks it.
func show_room(state: GameState, room: RoomState, person: PersonState, chosen: bool) -> void:
	room_id = room.id
	var error: StringName = StaffRules.assign_error(state, person.id, room.id)
	disabled = not error.is_empty()
	set_pressed_no_signal(chosen)
	var line: String = (
		PersonnelText.refusal(error) if disabled else StaffEffect.of_assign(state, room, person)
	)
	words = [PersonnelText.room_name(state, room), PersonnelText.posts(state, room), line]
	tooltip_text = words[0]
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if button_pressed:
		draw_rect(rect, Color(RefPaint.AMBER, 0.28))
		draw_rect(Rect2(0, 0, 5, size.y), RefPaint.AMBER.darkened(0.2))
	elif is_hovered() and not disabled:
		draw_rect(rect, Color(DeskPaint.INK, 0.06))
	draw_line(Vector2(0, size.y), size, Color(DeskPaint.INK, 0.2), 1.0)
	var ink: Color = DeskPaint.INK_DIM if disabled else DeskPaint.INK
	var low: Color = DeskPaint.INK_DIM if disabled else DeskPaint.INK_GREEN
	var first: float = size.y * (0.5 if words[2].is_empty() else 0.32)
	var posts: RefText = RefText.make(RefText.LABEL_MEDIUM, 17, DeskPaint.INK_DIM)
	posts.draw(self, Vector2(size.x - _PAD, first), words[1], "rm")
	var room: float = size.x - _PAD * 3.0 - posts.width(words[1])
	RefFit.shrunk(RefText.make(RefText.LABEL, 20, ink), words[0], room, 14).draw(
		self, Vector2(_PAD, first), words[0], "lm"
	)
	var under: RefText = RefText.make(RefText.LABEL_MEDIUM, 17, low)
	RefFit.shrunk(under, words[2], size.x - _PAD * 2.0, 13).draw(
		self, Vector2(_PAD, size.y * 0.72), words[2], "lm"
	)
	if has_focus(true):
		draw_rect(rect.grow(-1.0), DeskPaint.INK, false, 2.0)
