class_name TrayArrow
extends RefKey
## The small arrow keys at the ends of a console tray strip that scrolls (owner request after
## M6-03): the right key shows while there is more to the right and a press scrolls one card
## on; the left key (added by attach() too) shows once the strip has scrolled and a press
## scrolls one card back.
## Bible: docs/content/interface-reference.md section 8

## Pixels one press scrolls (a card and its gap).
const STEP: int = 114

var _scroll: ScrollContainer = null
var _back: bool = false


## Watches [param scroll] with a right key over its right end and a left key over its left
## end.
func attach(scroll: ScrollContainer) -> void:
	_watch(scroll, false)
	TrayArrow.new()._watch(scroll, true)


## The key over the other end that scrolls back, or null on a left key.
func get_back_key() -> TrayArrow:
	if _back or _scroll == null:
		return null
	for child: Node in _scroll.get_parent().get_children():
		var key: TrayArrow = child as TrayArrow
		if key != null and key._back and key._scroll == _scroll:
			return key
	return null


## True on the key that scrolls back (left).
func is_back() -> bool:
	return _back


func _watch(scroll: ScrollContainer, back: bool) -> void:
	_scroll = scroll
	_back = back
	icon_id = &"arrow_left" if back else &"arrow"
	name = "TrayArrowBack" if back else "TrayArrow"
	z_index = 2
	skin = RefKey.Finish.DISC
	pressed.connect(func() -> void: _scroll.scroll_horizontal += -STEP if _back else STEP)
	scroll.get_parent().add_child(self)


func _process(_delta: float) -> void:
	if _scroll == null or not _scroll.is_visible_in_tree():
		visible = false
		return
	var bar: HScrollBar = _scroll.get_h_scroll_bar()
	var scrolls: bool = bar.max_value - bar.page > 1.0
	if _back:
		visible = scrolls and bar.value > 1.0
	else:
		visible = scrolls and bar.value < bar.max_value - bar.page - 1.0
	size = Vector2(38, 38)
	var x: float = 0.0 if _back else _scroll.size.x - size.x
	global_position = _scroll.global_position + Vector2(x, (_scroll.size.y - size.y) * 0.5)
