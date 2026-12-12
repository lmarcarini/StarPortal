## Tests that the pixel portrait fills the portrait window at every size the game gives it
## (owner fix 2026-12-12: it sat as a small box inside the call and report windows): whole
## scales only, no part of the window left bare, and the top of the head never cropped.
## Bible: docs/content/dialogue-screen.md section 3; docs/content/portraits.md
extends GdUnitTestSuite

## Video areas of the report window (320 px) and the calls at 1280, 1600 and 1920 wide.
const AREAS: Array[Vector2] = [
	Vector2(157, 157), Vector2(141, 141), Vector2(177, 177), Vector2(213, 213)
]


func _renderer(area: Vector2) -> PixelPortrait:
	var def := PortraitDef.new()
	def.id = &"fit_test"
	def.kind = &"pixel"
	var renderer: PixelPortrait = auto_free(PortraitRenderer.create(def))
	renderer.set_animated(false)
	renderer.size = area
	return renderer


func test_the_scale_is_whole_and_fills_most_of_the_window() -> void:
	for area: Vector2 in AREAS:
		var side: int = PixelPortrait.scale_for(area) * PortraitPainter.SIZE
		assert_int(side).is_greater_equal(int(area.x * PixelPortrait.FIT_SHARE))


func test_a_small_window_is_covered_not_boxed() -> void:
	var rect: Rect2 = _renderer(Vector2(157, 157)).portrait_rect()
	assert_bool(rect.encloses(Rect2(Vector2.ZERO, Vector2(157, 157)))).is_true()


func test_the_top_of_the_head_is_never_cropped() -> void:
	for area: Vector2 in AREAS:
		var renderer: PixelPortrait = _renderer(area)
		var scale: int = PixelPortrait.scale_for(area)
		assert_float(renderer.portrait_rect().position.y).is_greater_equal(
			-PixelPortrait.TOP_CROP * scale
		)


func test_a_fitting_portrait_rests_on_the_bottom_edge() -> void:
	var rect: Rect2 = _renderer(Vector2(213, 213)).portrait_rect()
	assert_float(rect.end.y).is_equal(213.0)
	assert_float(rect.size.x).is_equal(192.0)
