## The plan in 3D (M16-12): picking a floor cell by ray, the camera-driven view, the cell
## cursor turning with the camera, tag text and the floor shapes.
## Design: docs/content/base-3d.md sections 2 and 5
extends GdUnitTestSuite

const BOUNDS: Rect2 = Rect2(-1.5, -1.5, 96.0, 54.0)


func _camera() -> BaseCamera:
	var camera: BaseCamera = auto_free(BaseCamera.new())
	camera.frame(BOUNDS, 16.0 / 9.0)
	add_child(camera)
	return camera


func test_a_ray_through_a_cell_centre_picks_that_cell() -> void:
	var camera: BaseCamera = _camera()
	camera.zoom_by(0.8)
	for cell: Vector2i in [Vector2i(3, 2), Vector2i(10, 6), Vector2i(0, 0)]:
		camera.target = BaseKit.cell_center(cell)
		var point: Vector2 = camera.unproject_position(BaseKit.cell_center(cell))
		var spot: Vector2 = PlanPicker.spot(camera, point)
		assert_vector(spot).is_equal_approx(Vector2(cell) + Vector2(0.5, 0.5), Vector2(0.02, 0.02))
		assert_vector(Vector2(Vector2i(spot.floor()))).is_equal(Vector2(cell))


func test_spot_and_world_are_inverse() -> void:
	var world := Vector3(9.0, 0.0, 6.0)
	var back: Vector3 = PlanPicker.to_world(PlanPicker.to_spot(world))
	assert_vector(back).is_equal_approx(world, Vector3(0.001, 0.001, 0.001))
	assert_vector(PlanPicker.to_spot(Vector3.ZERO)).is_equal(Vector2(0.5, 0.5))


func test_camera_view_zooms_and_pans_the_camera() -> void:
	var camera: BaseCamera = _camera()
	var view := CameraZoomPan.new(camera, func() -> float: return 720.0)
	assert_bool(view.drives_camera()).is_true()
	var whole: float = camera.size
	view.zoom_by(ZoomPan.STEP, Vector2.ZERO)
	assert_float(camera.size).is_less(whole)
	view.zoom_by(1.0 / ZoomPan.STEP, Vector2.ZERO)
	assert_float(camera.size).is_equal_approx(whole, 0.01)
	camera.zoom_by(1.0)
	var before: Vector3 = camera.target
	view.pan(Vector2(100.0, 0.0))
	assert_float(camera.target.distance_to(before)).is_greater(0.5)


func test_arrow_steps_turn_with_the_camera() -> void:
	var camera: BaseCamera = _camera()
	var view := CameraZoomPan.new(camera, func() -> float: return 720.0)
	assert_vector(Vector2(view.cursor_step(Vector2i.UP))).is_equal(Vector2(-1, 0))
	assert_vector(Vector2(view.cursor_step(Vector2i.RIGHT))).is_equal(Vector2(0, -1))
	camera.snap_to(1)
	assert_vector(Vector2(view.cursor_step(Vector2i.UP))).is_equal(Vector2(0, -1))
	camera.snap_to(2)
	assert_vector(Vector2(view.cursor_step(Vector2i.UP))).is_equal(Vector2(1, 0))
	camera.snap_to(3)
	assert_vector(Vector2(view.cursor_step(Vector2i.UP))).is_equal(Vector2(0, 1))


func test_flat_zoom_pan_keeps_arrow_steps() -> void:
	var view := ZoomPan.new()
	assert_bool(view.drives_camera()).is_false()
	assert_vector(Vector2(view.cursor_step(Vector2i.LEFT))).is_equal(Vector2(-1, 0))


func test_tag_lines_shorten_with_the_room() -> void:
	var tags: PlanTags = auto_free(PlanTags.new())
	var tile := PlanTile.new()
	tile.name = "COMMAND CENTRE"
	tile.slots = 4
	tile.letters = ["S", "T"]
	var full: Array[String] = tags.lines(tile, 300.0)
	assert_str(full[0]).is_equal("COMMAND CENTRE")
	assert_str(full[1]).is_equal("2/4")
	var small: Array[String] = tags.lines(tile, 80.0)
	assert_str(small[1]).is_equal("")
	tile.name = "A VERY LONG ROOM NAME INDEED, PSEUDO-LOCALISED AS WELL"
	assert_str(tags.lines(tile, 80.0)[0]).ends_with("…")
	tile.name = "COMMAND CENTRE"
	assert_array(tags.lines(tile, 20.0)).is_empty()
	tile.power_view = true
	tile.mw = "+30 MW"
	assert_str(tags.lines(tile, 300.0)[1]).is_equal("+30 MW")


func test_floor_shapes_sit_over_their_cells() -> void:
	var cells := Rect2i(Vector2i(2, 1), Vector2i(2, 3))
	var slab: MeshInstance3D = auto_free(PlanFrames.slab(cells, Color(1, 0, 0, 0.4)))
	assert_vector(slab.position).is_equal_approx(
		Vector3(7.5, 0.035, 6.0), Vector3(0.01, 0.01, 0.01)
	)
	var ring: Node3D = auto_free(PlanFrames.outline(cells, Color.WHITE))
	assert_int(ring.get_child_count()).is_equal(4)
	var edge: MeshInstance3D = auto_free(PlanFrames.edge(Vector2i(1, 1), 0, Color.GREEN))
	assert_float(edge.position.x).is_equal_approx(4.5, 0.01)


## The room whose breaker is pointed at gets the bright floor and outline; the others dim.
func test_the_lit_room_stands_out_on_the_floor() -> void:
	var state: GameState = ConstructionFixture.state()
	var plan: BasePlan = auto_free(BasePlan.new())
	var overlay: PlanOverlay3D = auto_free(PlanOverlay3D.new())
	overlay.bind(plan, null)
	plan.power_view = true
	var gate: RoomState = PowerFixture.first_room(state, &"room_gate")
	plan.level = gate.level
	assert_int(_count(overlay.specs_now(state), PlanOverlay3D.LIT_TINT)).is_equal(0)
	plan.lit_room = gate.id
	var specs: Array[PlanOverlay3D.Spec] = overlay.specs_now(state)
	assert_int(_count(specs, PlanOverlay3D.LIT_TINT)).is_equal(1)
	assert_int(_count(specs, PlanOverlay3D.LIT)).is_equal(1)
	assert_int(_count(specs, PlanOverlay3D.AMBER_TINT)).is_equal(0)
	plan.level = gate.level + 1
	assert_int(_count(overlay.specs_now(state), PlanOverlay3D.LIT)).is_equal(0)


func _count(specs: Array[PlanOverlay3D.Spec], color: Color) -> int:
	var matches: Callable = func(spec: PlanOverlay3D.Spec) -> bool: return spec.color == color
	return specs.filter(matches).size()
