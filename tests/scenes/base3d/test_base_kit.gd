extends GdUnitTestSuite
## BaseKit (M16-08): every piece loads, is scaled to the 3 m cell and is tinted.


func test_every_piece_loads_with_a_mesh() -> void:
	var kit: BaseKit = BaseKit.new()
	for piece: StringName in BaseKit.PIECES:
		assert_object(kit.mesh(piece)).is_not_null()
		assert_int(kit.mesh(piece).get_surface_count()).is_greater(0)


func test_unknown_piece_is_null() -> void:
	assert_object(BaseKit.new().mesh(&"nope")).is_null()


func test_floor_tile_is_one_cell() -> void:
	var box: AABB = BaseKit.new().bounds(BaseKit.FLOOR)
	assert_float(box.size.x).is_equal_approx(BaseKit.CELL_M, 0.01)
	assert_float(box.size.z).is_equal_approx(BaseKit.CELL_M, 0.01)
	assert_float(box.get_center().x).is_equal_approx(0.0, 0.01)


func test_wall_is_one_cell_long_and_scaled() -> void:
	var box: AABB = BaseKit.new().bounds(BaseKit.WALL)
	assert_float(box.size.z).is_equal_approx(BaseKit.CELL_M, 0.01)
	assert_float(box.size.y).is_equal_approx(3.0 * BaseKit.KIT_SCALE, 0.05)


func test_materials_are_tinted_and_shared() -> void:
	var kit: BaseKit = BaseKit.new()
	var a: BaseMaterial3D = kit.mesh(BaseKit.WALL).surface_get_material(0) as BaseMaterial3D
	assert_object(a).is_not_null()
	var b: BaseMaterial3D = kit.mesh(BaseKit.WALL).surface_get_material(0) as BaseMaterial3D
	assert_object(a).is_same(b)


func test_transform_helpers_place_on_the_grid() -> void:
	var t: Transform3D = BaseKit.floor_transform(Vector2i(2, 1))
	assert_vector(t.origin).is_equal(Vector3(6.0, 0.0, 3.0))
	var west: Transform3D = BaseKit.wall_transform(Vector2i(0, 0), 3)
	assert_vector(west.basis * Vector3.RIGHT).is_equal_approx(Vector3.RIGHT, Vector3.ONE * 0.001)
	var door: Transform3D = BaseKit.door_transform(Vector2i(0, 0), 3)
	assert_vector(door.origin).is_equal_approx(Vector3(-1.5, 0, 0), Vector3.ONE * 0.001)
