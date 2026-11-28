## The tray arrows (owner fix 2026-11-28): the right key scrolls on while there is more to the
## right; once scrolled, a left key appears that scrolls back.
## Bible: docs/content/interface-reference.md section 8
extends GdUnitTestSuite

var _holder: Control
var _scroll: ScrollContainer


func before_test() -> void:
	_holder = Control.new()
	_holder.size = Vector2(400, 160)
	add_child(_holder)
	_scroll = ScrollContainer.new()
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size = Vector2(400, 160)
	var row := HBoxContainer.new()
	for k: int in 8:
		var card := Control.new()
		card.custom_minimum_size = Vector2(110, 120)
		row.add_child(card)
	_scroll.add_child(row)
	_holder.add_child(_scroll)


func after_test() -> void:
	_holder.free()


func test_left_key_appears_once_scrolled_and_scrolls_back() -> void:
	var right := TrayArrow.new()
	right.attach(_scroll)
	var left: TrayArrow = right.get_back_key()
	assert_object(left).is_not_null()
	assert_bool(left.is_back()).is_true()
	await await_idle_frame()
	await await_idle_frame()
	right._process(0.0)
	left._process(0.0)
	assert_bool(right.visible).is_true()
	assert_bool(left.visible).is_false()
	right.pressed.emit()
	await await_idle_frame()
	right._process(0.0)
	left._process(0.0)
	assert_int(_scroll.scroll_horizontal).is_equal(TrayArrow.STEP)
	assert_bool(left.visible).is_true()
	assert_float(left.position.x).is_equal(0.0)
	left.pressed.emit()
	assert_int(_scroll.scroll_horizontal).is_equal(0)
