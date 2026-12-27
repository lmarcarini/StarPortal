class_name DigConfirm
extends Control
## The paper card DIG opens beside the level keys (owner playtest 2026-12-27: one click spent
## $1.5M): what digging the next level costs and how long it takes, or, while a level is being
## dug, what stopping gives back; one key does it and one leaves it. Esc closes it too. Emits only.
## Bible: docs/content/interface-reference.md section 8 (base_levels)

## The player said yes to the question titled [param asked].
signal confirmed(asked: String)

const SIZE: Vector2 = Vector2(330, 158)
## Gap between the card and the level keys.
const GAP: float = 16.0

var yes_key: RefKey = RefKey.new()
var no_key: RefKey = RefKey.new()

var _title: String = ""
var _line: String = ""


func _init() -> void:
	name = &"DigConfirm"
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = SIZE
	# Over the plan and the room card, which stands on the same ground.
	z_index = 5
	visible = false
	yes_key.name = "Yes"
	yes_key.style = RefPaint.KeyStyle.AMBER
	no_key.name = "No"
	var x: float = 16.0
	for key: RefKey in [yes_key, no_key]:
		key.skin = RefKey.Finish.PAPER
		key.label_size = 20
		key.position = Vector2(x, SIZE.y - 60.0)
		key.size = Vector2(143, 44)
		add_child(key)
		x += 155.0
	yes_key.pressed.connect(_on_yes)
	no_key.pressed.connect(close)


## Asks [param question] (DigButton.question()), the card's right edge at [param right].
func ask(question: PackedStringArray, right: Vector2) -> void:
	_title = question[0]
	_line = question[1]
	yes_key.label = question[2]
	no_key.label = question[3]
	position = right - Vector2(SIZE.x, 0)
	# In front for the pointer too: z_index only draws it there.
	move_to_front()
	show()
	queue_redraw()
	no_key.grab_focus(true)


## Closes the card; nothing is dug or stopped.
func close() -> void:
	hide()


func _on_yes() -> void:
	close()
	confirmed.emit(_title)


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	RefPaint.paper(self, Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0))
	var room: float = size.x - 32.0
	var title: RefText = RefText.make(RefText.LABEL, 24, RefPaint.INK, 1.0)
	RefFit.shrunk(title, _title, room, 16).draw(self, Vector2(16, 30), _title, "lm")
	var line: RefText = RefText.make(RefText.LABEL_MEDIUM, 19, RefPaint.INK)
	RefFit.shrunk(line, _line, room, 13).draw(self, Vector2(16, 66), _line, "lm")
