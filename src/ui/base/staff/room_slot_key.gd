class_name RoomSlotKey
extends Button
## One empty place in the room card's staff row (owner playtest 2026-12-26): a dashed box with a
## plus. A press opens the [RoomStaffPicker]. In a room that is a site or coming down it has no
## plus, cannot be pressed, and its hover card says why.
## Bible: docs/content/interface-reference.md section 8 (room_panel)

const INK: Color = Color8(100, 76, 44)
const HOT: Color = Color8(150, 66, 20)

var _card: HoverCard = null


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	RefKeyLook.clear_boxes(self)
	_card = HoverCard.attach(self, "STAFF_SLOT_ASSIGN")
	for event: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		event.connect(queue_redraw)


## Lets the place be filled ([param is_open]) or not (the room isn't built); while
## [param is_picking] the hover card stays away, so it never covers the picker.
func show_place(is_open: bool, is_picking: bool) -> void:
	disabled = not is_open
	_card.set_text("STAFF_SLOT_ASSIGN" if is_open else "STAFF_ERR_NOT_BUILT")
	_card.is_quiet = is_picking
	if is_picking:
		_card.hide()
	queue_redraw()


## The hover card's text key.
func get_help() -> String:
	return _card.get_text()


func _draw() -> void:
	var hot: bool = not disabled and (is_hovered() or has_focus(true))
	var ink: Color = HOT if hot else INK
	var rect := Rect2(Vector2.ZERO, size)
	if hot:
		draw_rect(rect, Color(RefPaint.AMBER, 0.25))
	var corners: PackedVector2Array = [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
		rect.position
	]
	for side: int in 4:
		draw_dashed_line(corners[side], corners[side + 1], ink, 2.0, 6.0)
	if not disabled:
		var plus := Rect2(rect.get_center() - Vector2(10, 10), Vector2(20, 20))
		RefIcons.draw(self, &"plus", plus, ink)
