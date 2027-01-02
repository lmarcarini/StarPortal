class_name RoomLeader
extends Control
## Keeps the selected room's card beside its room on the full-screen base, and draws the line from
## one to the other. The card follows the room when the view moves; with nothing selected there is
## no card and no line.
## Bible: docs/content/interface-reference.md section 4 (the Ring overlay)

const INK: Color = Color8(255, 240, 200)

## The Build or Staff tray open as a grid: the card stands clear of it.
var tray_grid: TrayGrid = null
## The chosen person's card: the room card stands clear of it too.
var staff_card: StaffCard = null

var _card: RoomCard = null
var _plan: BasePlan = null
var _host: BaseView3DHost = null


func _init() -> void:
	name = &"RoomLeader"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Follows [param card] for the room selected on [param plan], seen through [param host].
func bind(card: RoomCard, plan: BasePlan, host: BaseView3DHost) -> void:
	_card = card
	_plan = plan
	_host = host


func _process(_delta: float) -> void:
	if _card == null or not is_visible_in_tree():
		return
	queue_redraw()
	if _card.visible:
		var anchor: Vector2 = _anchor()
		var left: float = 0.0 if tray_grid == null else tray_grid.right_edge()
		if staff_card != null:
			left = maxf(left, staff_card.right_edge())
		_card.position = BaseLayout.card_position(anchor, _card.size, size, left)
		_card.stands_left = _card.position.x < anchor.x


## The middle of the selected room on screen; with no 3D view, a spot at the right.
func _anchor() -> Vector2:
	var at: Vector2 = _host.room_point(_plan.selected())
	return Vector2(size.x * 0.6, size.y * 0.4) if at == Vector2.INF else at


func _draw() -> void:
	if _card == null or not _card.visible:
		return
	var at: Vector2 = _host.room_point(_plan.selected())
	if at == Vector2.INF or not Rect2(Vector2.ZERO, size).has_point(at):
		return
	var right: bool = _card.position.x > at.x
	var edge: Vector2 = _card.position + Vector2(0.0 if right else _card.size.x, 58.0)
	draw_line(at + Vector2(0, 1.5), edge + Vector2(0, 1.5), Color(0, 0, 0, 0.5), 4.0, true)
	draw_line(at, edge, INK, 2.0, true)
	draw_circle(at, 7.0, Color(0, 0, 0, 0.5), true, -1.0, true)
	draw_circle(at, 5.0, INK, true, -1.0, true)
