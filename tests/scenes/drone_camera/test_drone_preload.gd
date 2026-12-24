## Tests for what keeps the Drone's view from pausing: shaders and textures stay loaded, the
## warm-up set holds everything a set can have, and photos are saved off the main thread while
## still being readable.
## Bible: docs/content/act1-locations.md section 6 (way 1)
extends GdUnitTestSuite

const WORLD: StringName = &"test_preload_world"


func after_test() -> void:
	DronePhotoSaver.set_game(0)
	DronePhotoSaver.remove(WORLD)


func _scene() -> WorldScene:
	var state: GameState = ClassicStart.new_game(7, Registry.balance())
	assert_bool(GameSetup.build_new(state, GameDefs.from_registry(Registry)).is_ok).is_true()
	return SceneNow.of(state, state.galaxy.home().id)


func _image(color: Color) -> Image:
	var image: Image = Image.create(8, 8, false, Image.FORMAT_RGB8)
	image.fill(color)
	return image


func test_shaders_and_textures_stay_loaded() -> void:
	var path: String = "res://src/scenes/drone_camera/drone_sky.gdshader"
	assert_object(DroneAssets.shader(path)).is_not_null()
	assert_bool(DroneAssets.is_kept(path)).is_true()
	assert_object(DroneAssets.shader(path)).is_same(DroneAssets.shader(path))
	assert_object(DroneGroundSurfaces.colour_texture(DroneGroundSurfaces.ROCK)).is_not_null()


func test_the_warm_up_set_has_everything() -> void:
	var spec: DroneSetSpec = DroneWarmUp.spec_of(_scene())
	assert_object(spec.water).is_not_null()
	assert_int(spec.precip).is_not_equal(DroneSetSpec.Precip.NONE)
	assert_float(spec.fog_density).is_greater(0.0)
	assert_float(spec.cloud_cover).is_greater(0.0)
	assert_float(spec.shimmer).is_greater(0.0)
	assert_float(spec.sky_body_size).is_greater(0.0)
	var worn: Array[StringName] = []
	for prop: DronePropSpec in spec.props:
		worn.append(DroneModels.model_of(prop))
	for kind: StringName in DroneModels.BY_KIND:
		for model: StringName in DroneModels.BY_KIND[kind]:
			assert_array(worn).contains([model])
	assert_object(DroneWarmUp.spec_of(null)).is_null()


func test_the_warm_up_set_builds_and_keeps_its_materials() -> void:
	var root: Node3D = DroneSetRenderer.build(DroneWarmUp.spec_of(_scene()))
	DroneWarmUp.keep(root)
	root.free()
	assert_bool(DroneWarmUp.is_done()).is_true()


func test_a_picture_knows_its_set() -> void:
	var spec: DroneSetSpec = DroneSetBuilder.for_scene(_scene())
	var picture: SubViewport = DroneCamera.framed(spec, "")
	assert_bool(DroneCamera.is_of(picture, DroneSetBuilder.for_scene(_scene()))).is_true()
	spec.ground_color = Color.RED
	assert_bool(DroneCamera.is_of(picture, spec)).is_false()
	DroneCamera.draw_once(picture)
	assert_int(picture.render_target_update_mode).is_equal(SubViewport.UPDATE_ONCE)
	DroneCamera.draw_always(picture, "stamp")
	assert_int(picture.render_target_update_mode).is_equal(SubViewport.UPDATE_ALWAYS)
	assert_str((picture.get_node(^"Stamp") as Label).text).is_equal("stamp")
	picture.free()


func test_a_photo_is_readable_while_and_after_it_is_saved() -> void:
	assert_bool(DronePhotoSaver.save(WORLD, null)).is_false()
	assert_bool(DronePhotoSaver.save(WORLD, _image(Color.RED))).is_true()
	assert_object(DronePhotoSaver.photo_of(WORLD)).is_not_null()
	assert_bool(DronePhotoSaver.save(WORLD, _image(Color.BLUE))).is_true()
	DronePhotoSaver.wait(WORLD)
	assert_bool(DronePhotoSaver.is_saving(WORLD)).is_false()
	assert_bool(DronePhotoRules.has_saved(WORLD)).is_true()
	var saved: Color = DronePhotoSaver.photo_of(WORLD).get_image().get_pixel(2, 2)
	assert_float(saved.b).is_greater(0.9)
	DronePhotoSaver.save(WORLD, _image(Color.RED))
	DronePhotoSaver.remove(WORLD)
	assert_object(DronePhotoSaver.photo_of(WORLD)).is_null()


## World ids repeat from game to game, for different places: each game keeps its own photos.
func test_a_photo_of_one_game_is_not_shown_in_another() -> void:
	DronePhotoSaver.set_game(1)
	DronePhotoSaver.save(WORLD, _image(Color.RED))
	var ground: String = DronePhotoRules.ground_path(WORLD, 0, false)
	DronePhotoSaver.set_game(2)
	assert_object(DronePhotoSaver.photo_of(WORLD)).is_null()
	assert_str(DronePhotoRules.ground_path(WORLD, 0, false)).is_not_equal(ground)
	DronePhotoSaver.set_game(1)
	assert_object(DronePhotoSaver.photo_of(WORLD)).is_not_null()
	DronePhotoSaver.remove(WORLD)
