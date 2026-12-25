class_name RoomFaceKey
extends Button
## One person in the room panel's staff row (owner playtest 2026-12-22): their face, dimmed
## while they are not in the room or rest, with a small cross in the corner. A moon in the lower
## corner marks someone resting (owner, 2026-12-25). A press takes them out of the room; under the
## pointer the cross turns red and the hover card says so, and what they are doing now.
## Bible: docs/content/interface-reference.md section 8 (room_panel)

## The key was pressed: unassign [param person_id].
signal remove_pressed(person_id: StringName)

const CROSS: float = 22.0
const MOON: float = 30.0

var _person: PersonState = null
var _arrived: bool = true
var _resting: bool = false
var _card: HoverCard = null


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	focus_mode = Control.FOCUS_ALL
	RefKeyLook.clear_boxes(self)
	pressed.connect(_on_pressed)
	for event: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		event.connect(queue_redraw)


## Shows [param person] of [param state], dimmed until they have [param arrived] and while they
## rest.
func show_person(state: GameState, person: PersonState, arrived: bool) -> void:
	_person = person
	_arrived = arrived
	_resting = ShiftRules.is_at_rest(person)
	var help: String = tr(&"STAFF_FACE_REMOVE").format(
		{"name": person.name, "doing": PersonCardText.activity(state, person)}
	)
	if _card == null:
		_card = HoverCard.attach(self, help)
	_card.set_text(help)
	queue_redraw()


## The person shown.
func get_person() -> PersonState:
	return _person


## True while the moon shows.
func is_resting() -> bool:
	return _resting


func _on_pressed() -> void:
	if _person != null:
		remove_pressed.emit(_person.id)


func _draw() -> void:
	if _person == null:
		return
	var rect := Rect2(Vector2.ZERO, size)
	FaceTile.draw_face(self, rect, _person)
	if _resting or not _arrived:
		draw_rect(rect, Color(0, 0, 0, 0.55))
	if _resting:
		var badge := Rect2(2.0, size.y - MOON - 2.0, MOON, MOON)
		draw_rect(badge, Color(0, 0, 0, 0.75))
		RefIcons.draw(self, &"moon", badge.grow(-5.0), RefPaint.AMBER)
	var hot: bool = is_hovered() or has_focus(true)
	var box := Rect2(size.x - CROSS - 2.0, 2.0, CROSS, CROSS)
	draw_rect(box, RefPaint.RED if hot else Color(0, 0, 0, 0.65))
	var arm := Vector2(5.0, 5.0)
	var mid: Vector2 = box.get_center()
	draw_line(mid - arm, mid + arm, RefPaint.TEXT, 2.5, true)
	draw_line(mid + Vector2(-arm.x, arm.y), mid + Vector2(arm.x, -arm.y), RefPaint.TEXT, 2.5, true)
	if hot:
		RefPaint.outline(self, rect, RefPaint.RED, 2.0)
