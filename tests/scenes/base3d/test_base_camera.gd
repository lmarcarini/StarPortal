## BaseCamera, BaseView3D input helpers and BaseMarkers3D (M16-10).
## Design: docs/content/base-3d.md section 2
extends GdUnitTestSuite

const BOUNDS: Rect2 = Rect2(-1.5, -1.5, 96.0, 54.0)


func _camera() -> BaseCamera:
	var camera: BaseCamera = auto_free(BaseCamera.new())
	camera.frame(BOUNDS, 16.0 / 9.0)
	return camera


func test_whole_level_is_centred_and_zoom_narrows_the_view() -> void:
	var camera: BaseCamera = _camera()
	assert_float(camera.target.x).is_equal_approx(BOUNDS.get_center().x, 0.01)
	var whole: float = camera.size
	camera.zoom_by(1.0)
	assert_float(camera.size).is_less(whole)
	camera.zoom_by(5.0)
	assert_float(camera.zoom()).is_equal(1.0)
	camera.zoom_by(-5.0)
	assert_float(camera.size).is_equal_approx(whole, 0.001)


func test_pan_stays_inside_the_bounds() -> void:
	var camera: BaseCamera = _camera()
	camera.zoom_by(1.0)
	camera.pan(Vector2(1000.0, 1000.0))
	assert_bool(BOUNDS.has_point(Vector2(camera.target.x, camera.target.z))).is_true()
	camera.pan(Vector2(-5000.0, -5000.0))
	assert_bool(BOUNDS.has_point(Vector2(camera.target.x, camera.target.z))).is_true()


## A level smaller than the height asked for is shown whole; a larger one is zoomed to it.
func test_zoom_to_height_shows_small_levels_whole() -> void:
	var camera: BaseCamera = auto_free(BaseCamera.new())
	camera.frame(Rect2(0.0, 0.0, 60.0, 39.0), 16.0 / 9.0)
	camera.zoom_to_height(BaseView3D.START_HEIGHT_M)
	assert_float(camera.zoom()).is_equal(0.0)
	camera.frame(Rect2(0.0, 0.0, 108.0, 60.0), 16.0 / 9.0)
	camera.zoom_to_height(BaseView3D.START_HEIGHT_M)
	assert_float(camera.size).is_equal_approx(BaseView3D.START_HEIGHT_M, 0.01)


func test_whole_zoom_does_not_pan_away() -> void:
	var camera: BaseCamera = _camera()
	var before: Vector3 = camera.target
	camera.pan(Vector2(30.0, 30.0))
	assert_vector(camera.target).is_equal_approx(before, Vector3(8.0, 0.0, 8.0))


func test_snap_sets_the_quarter_and_yaw() -> void:
	var camera: BaseCamera = _camera()
	camera.snap_to(3)
	assert_int(camera.quarter()).is_equal(3)
	assert_float(camera.yaw()).is_equal_approx(-PI * 1.5, 0.001)
	assert_float(camera.transform.basis.get_euler().x).is_less(0.0)


func test_turn_tweens_and_reports_at_the_end() -> void:
	var camera: BaseCamera = _camera()
	add_child(camera)
	var seen: Array[int] = []
	camera.turn_finished.connect(seen.append)
	camera.turn(1)
	assert_bool(camera.is_turning()).is_true()
	assert_array(seen).is_empty()
	camera.turn(1)
	assert_int(camera.quarter()).is_equal(1)
	await await_signal_on(camera, "turn_finished", [], 2000)
	assert_array(seen).is_equal([1])
	assert_float(camera.yaw()).is_equal_approx(-PI * 0.5, 0.001)


func test_keys_turn_and_edges_pan() -> void:
	var press: InputEventKey = InputEventKey.new()
	press.physical_keycode = KEY_E
	press.pressed = true
	assert_int(BaseView3D.turn_step(press)).is_equal(1)
	press.physical_keycode = KEY_Q
	assert_int(BaseView3D.turn_step(press)).is_equal(-1)
	press.physical_keycode = KEY_A
	assert_int(BaseView3D.turn_step(press)).is_equal(0)
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_LEFT_STICK
	pad.pressed = true
	assert_int(BaseView3D.turn_step(pad)).is_equal(-1)
	var extent: Vector2 = Vector2(400, 300)
	assert_vector(BaseView3D.edge_pan(Vector2(2, 150), extent)).is_equal(Vector2(-1, 0))
	assert_vector(BaseView3D.edge_pan(Vector2(200, 2), extent)).is_equal(Vector2(0, 1))
	assert_vector(BaseView3D.edge_pan(Vector2(200, 150), extent)).is_equal(Vector2.ZERO)
	assert_vector(BaseView3D.edge_pan(Vector2(-5, 150), extent)).is_equal(Vector2.ZERO)


func test_lift_and_stairs_get_arrows_for_the_levels_they_join() -> void:
	var base := BaseState.new()
	base.grid_size = Vector2i(10, 10)
	for i: int in 3:
		base.levels.append(LevelState.new())
	for level: int in [1, 2, 3]:
		base.add_room(StartingBase.LIFT_DEF, level, Vector2i(2, 2))
	base.add_room(BaseRules.STAIRS_DEF, 1, Vector2i(6, 6))
	base.add_room(BaseRules.STAIRS_DEF, 2, Vector2i(6, 6))
	var defs: Dictionary = {}
	for def: DefBase in Registry.get_all_of(RoomDef):
		defs[def.id] = def
	assert_int(BaseMarkers3D.arrows(base, 1, defs).size()).is_equal(2)
	assert_int(BaseMarkers3D.arrows(base, 2, defs).size()).is_equal(3)
	assert_int(BaseMarkers3D.arrows(base, 3, defs).size()).is_equal(1)
	var up: bool = false
	for arrow: BaseMarkers3D.Arrow in BaseMarkers3D.arrows(base, 3, defs):
		up = arrow.up
	assert_bool(up).is_true()
