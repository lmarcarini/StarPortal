## Tests for the dashed line of a STAFF drag: it goes when the drag ends, also when the tray freed
## the dragged tile meanwhile (Act 1 playtest: the line stayed on the plan).
## Bible: docs/content/interface-reference.md section 8
extends GdUnitTestSuite

var _root: Control = null
var _line: StaffDragLine = null
var _tile: StaffFaceKey = null


func before_test() -> void:
	_root = Control.new()
	_root.size = Vector2(800, 600)
	add_child(_root)
	_line = StaffDragLine.new()
	_root.add_child(_line)
	_tile = _add_tile()


func after_test() -> void:
	_root.free()


func _add_tile() -> StaffFaceKey:
	var tile := StaffFaceKey.new()
	tile.person_id = &"p1"
	_root.add_child(tile)
	return tile


func test_the_line_goes_when_the_drag_ends() -> void:
	StaffDragLine.begin(_tile)
	assert_bool(_line.is_showing()).is_true()
	await get_tree().process_frame
	assert_bool(_line.is_showing()).is_false()


func test_a_drawn_line_goes_with_a_freed_tile() -> void:
	_line.show_line(_tile, Vector2(300, 300))
	await get_tree().process_frame
	await get_tree().process_frame
	_tile.free()
	var draws: Array[int] = [0]
	_line.draw.connect(func() -> void: draws[0] += 1)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(draws[0]).is_greater(0)


func test_the_line_follows_the_new_tile_of_the_same_person() -> void:
	_line.show_line(_tile, Vector2(300, 300))
	_tile.free()
	_tile = _add_tile()
	await get_tree().process_frame
	assert_bool(_line.is_showing()).is_true()
