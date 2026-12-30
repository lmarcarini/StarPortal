extends GdUnitTestSuite
## The open wormhole in the Drone's pictures (DronePortal): there in the Drone's own sets, absent
## from the sets others take, moving, and kept out of the heat shimmer's and the thermal
## camera's way.


func _facts() -> WorldFacts:
	return WorldFactRules.derive(&"portal_world", false)


func _drone_set() -> Node3D:
	return auto_free(DroneSetRenderer.build(DroneSetBuilder.for_scene(_facts().scene())))


func test_the_drone_sees_the_portal_open_with_its_lamps_lit() -> void:
	var root: Node3D = _drone_set()
	assert_object(root.get_node_or_null(^"Ring/Model/Portal/Water")).is_not_null()
	var ring := root.get_node(^"Ring/Model") as MeshInstance3D
	var lit: int = 0
	for surface: int in ring.mesh.get_surface_count():
		assert_object(ring.get_active_material(surface)).is_not_same(Ring3DBuild.lamp_off)
		if ring.get_active_material(surface) == Ring3DBuild.lamp_on:
			lit += 1
	assert_int(lit).is_equal(1)


func test_other_pictures_of_the_world_keep_a_closed_ring() -> void:
	for spec: DroneSetSpec in [
		DroneSetBuilder.build(_facts()),
		DroneGroundPose.trip(_facts(), 0),
		MenuWorldSet.ground_view(_facts())
	]:
		var root: Node3D = auto_free(DroneSetRenderer.build(spec))
		assert_object(root.get_node_or_null(^"Ring/Model")).is_not_null()
		assert_object(root.get_node_or_null(^"Ring/Model/Portal")).is_null()


func test_the_water_is_solid_so_heat_shimmer_does_not_hide_it() -> void:
	var water := _drone_set().get_node(^"Ring/Model/Portal/Water") as MeshInstance3D
	var shader: Shader = (water.material_override as ShaderMaterial).shader
	assert_bool(shader.code.contains("ALPHA")).is_false()


func test_the_water_moves() -> void:
	var portal: DronePortal = auto_free(DronePortal.new())
	var water := portal.get_node(^"Water") as MeshInstance3D
	portal.advance(1.5)
	var time: float = (water.material_override as ShaderMaterial).get_shader_parameter(&"time")
	assert_float(time).is_equal_approx(1.5, 0.001)


func test_its_light_is_fainter_under_the_sun_and_hidden_from_the_thermal_camera() -> void:
	var dark: DronePortal = auto_free(DronePortal.new(0.0))
	var sunny: DronePortal = auto_free(DronePortal.new(1.0))
	var light := dark.get_node(^"Light") as OmniLight3D
	assert_float((sunny.get_node(^"Light") as OmniLight3D).light_energy).is_less(light.light_energy)
	var root: Node3D = _drone_set()
	DroneThermal.set_on(root, true)
	assert_bool((root.get_node(^"Ring/Model/Portal/Light") as Node3D).visible).is_false()
	DroneThermal.set_on(root, false)
	assert_bool((root.get_node(^"Ring/Model/Portal/Light") as Node3D).visible).is_true()
