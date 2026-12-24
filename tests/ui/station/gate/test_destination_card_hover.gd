## Tests for a destination card's keys under the mouse (owner playtest 2026-12-22): on a card
## that is not selected they stay up while the pointer is on them, and a click on one runs only
## that key.
## Bible: docs/content/interface-reference.md section 5
extends GdUnitTestSuite

var _holder: Control = null
var _card: DestinationCard = null
var _flips: int = 0
var _orders: int = 0
var _selections: int = 0


func before_test() -> void:
	_flips = 0
	_orders = 0
	_selections = 0
	_holder = Control.new()
	_holder.size = Vector2(800, 600)
	add_child(_holder)
	_card = DestinationCard.new()
	var address: GateAddress = GateAddress.create([1, 2, 3, 4, 5, 6], 0)
	_card.show_destination(GateDestination.of(address, "Sill", &"world_sill"), "key", false)
	_card.position = Vector2(200, 200)
	_holder.add_child(_card)
	_card.size = DestinationCard.CARD_SIZE
	_card.order_requested.connect(func(_c: DestinationCard) -> void: _orders += 1)
	_card.selected.connect(func(_c: DestinationCard) -> void: _selections += 1)


func after_test() -> void:
	_holder.free()


func _move(to: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = to
	motion.global_position = to
	get_viewport().push_input(motion, true)


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = at
		click.global_position = at
		get_viewport().push_input(click, true)


func test_keys_hold_still_under_the_pointer() -> void:
	var key: IconKey = _card.find_child("TeamKey", true, false) as IconKey
	key.visibility_changed.connect(func() -> void: _flips += 1)
	_move(Vector2(210, 320))
	assert_bool(key.visible).is_true()
	var on_key: Vector2 = key.get_global_rect().get_center()
	for step: int in 6:
		_move(on_key + Vector2(step, 0))
		await get_tree().process_frame
		assert_bool(key.visible).is_true()
	assert_int(_flips).is_equal(1)
	_move(Vector2(700, 500))
	await get_tree().process_frame
	assert_bool(key.visible).is_false()


func test_a_click_on_a_key_runs_only_that_key() -> void:
	var key: IconKey = _card.find_child("TeamKey", true, false) as IconKey
	_move(Vector2(210, 320))
	var at: Vector2 = key.get_global_rect().get_center()
	_move(at)
	_click(at)
	assert_int(_orders).is_equal(1)
	assert_int(_selections).is_equal(0)


## Act 1 playtest: a click on the glyphs of an address card did nothing, and the wrong world was
## dialed.
func test_a_click_on_the_glyphs_selects_the_card() -> void:
	var address: GateAddress = GateAddress.create([1, 2, 3, 4, 5, 6, 7], 0)
	_card.show_destination(GateDestination.of(address, "", &""), "key", false)
	await get_tree().process_frame
	await get_tree().process_frame
	var glyphs: Array[Node] = _card.find_children("*", "GlyphIcon", true, false)
	assert_array(glyphs).is_not_empty()
	var at: Vector2 = (glyphs[2] as Control).get_global_rect().get_center()
	_move(at)
	_click(at)
	assert_int(_selections).is_equal(1)
