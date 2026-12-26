## A 3D picture drawn for the first time in small steps: grouped by material, all of it drawn in
## the end, and given back as it was.
## Bible: docs/bible/technical-architecture.md#signals-and-scenes
extends GdUnitTestSuite


func _box(material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = BoxMesh.new()
	node.material_override = material
	return node


func _picture() -> SubViewport:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	var red := StandardMaterial3D.new()
	for material: Material in [red, red, StandardMaterial3D.new()]:
		viewport.add_child(_box(material))
	return viewport


func test_things_in_the_same_material_are_one_group() -> void:
	var picture: SubViewport = _picture()
	var inner: SubViewport = _picture()
	picture.add_child(inner)
	add_child(picture)
	var sizes: Array[int] = []
	for group: Array in StepDrawing.groups_of(picture):
		sizes.append(group.size())
	assert_array(sizes).contains_exactly([2, 1])
	picture.free()


func test_a_slow_step_starts_again_from_one() -> void:
	assert_int(StepDrawing.next_count(0, 500.0)).is_equal(1)
	assert_int(StepDrawing.next_count(1, 0.0)).is_equal(2)
	assert_int(StepDrawing.next_count(StepDrawing.MOST, 0.0)).is_equal(StepDrawing.MOST)
	assert_int(StepDrawing.next_count(2, StepDrawing.FAST_MS + 1.0)).is_equal(2)
	assert_int(StepDrawing.next_count(3, StepDrawing.SLOW_MS + 1.0)).is_equal(1)


func test_the_picture_is_stopped_while_held_and_given_back() -> void:
	var picture: SubViewport = _picture()
	picture.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(picture)
	var steps: StepDrawing = StepDrawing.hold(picture)
	assert_int(picture.render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)
	var calls: Array[int] = []
	assert_bool(await steps.draw(func() -> void: calls.append(1))).is_true()
	assert_int(calls.size()).is_greater_equal(2)
	assert_int(picture.render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)
	steps.release()
	assert_int(picture.render_target_update_mode).is_equal(SubViewport.UPDATE_WHEN_VISIBLE)
	picture.free()


func test_a_picture_freed_half_way_ends_quietly() -> void:
	var picture: SubViewport = _picture()
	add_child(picture)
	var steps: StepDrawing = StepDrawing.hold(picture)
	picture.queue_free()
	assert_bool(await steps.draw()).is_false()
	steps.release()
