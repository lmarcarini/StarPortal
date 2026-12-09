## Render check for the Drone camera (M15-01): under a real display driver (xvfb-run) the set
## renders to a 320 x 240 picture that is not one flat colour; under the headless driver it
## returns null and the test passes without drawing.
## Bible: docs/content/act1-locations.md section 6 (way 1)
extends GdUnitTestSuite


func test_the_capture_is_a_picture_of_the_set() -> void:
	var facts := WorldFacts.new()
	facts.world_id = &"capture_a"
	facts.sun = WorldDef.Sun.YELLOW
	var camera: DroneCamera = auto_free(DroneCamera.new())
	add_child(camera)
	var image: Image = await camera.capture(DroneSetBuilder.build(facts), "TEST")
	if not DroneCamera.can_render():
		assert_object(image).is_null()
		return
	assert_int(image.get_width()).is_equal(DronePhotoRules.SIZE.x)
	assert_int(image.get_height()).is_equal(DronePhotoRules.SIZE.y)
	assert_bool(image.get_pixel(160, 10) != image.get_pixel(160, 230)).is_true()
