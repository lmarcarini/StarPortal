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


func test_every_terrain_and_weather_renders_a_picture() -> void:
	if not DroneCamera.can_render():
		return
	var cases: Array[Array] = [
		[WorldDef.Terrain.DUNES, WorldDef.Climate.ARID, WorldDef.Weather.EXTREMES],
		[WorldDef.Terrain.MOUNTAINOUS, WorldDef.Climate.FROZEN, WorldDef.Weather.STORMS],
		[WorldDef.Terrain.MARSH, WorldDef.Climate.TROPICAL, WorldDef.Weather.STORMS],
		[WorldDef.Terrain.ICE, WorldDef.Climate.FROZEN, WorldDef.Weather.CALM],
		[WorldDef.Terrain.BROKEN, WorldDef.Climate.TEMPERATE, WorldDef.Weather.CALM],
	]
	for index: int in cases.size():
		var facts := WorldFacts.new()
		facts.world_id = StringName("capture_t%d" % index)
		facts.terrain = cases[index][0]
		facts.climate = cases[index][1]
		facts.weather = cases[index][2]
		facts.sun = WorldDef.Sun.WHITE
		var camera: DroneCamera = auto_free(DroneCamera.new())
		add_child(camera)
		var image: Image = await camera.capture(DroneSetBuilder.build(facts), "TEST")
		assert_int(image.get_width()).is_equal(DronePhotoRules.SIZE.x)
		assert_bool(image.get_pixel(160, 10) != image.get_pixel(160, 230)).is_true()
